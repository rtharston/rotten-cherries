extends Node2D

# One playthrough of a world, until the creature dies. It continues from where
# the world was last saved. It saves again every so often (see AutosaveTimer), and
# when pausing, leaving or closing the game.

signal exit_requested
signal score_changed(new_score: int)

const FIREBALL_SCENE = preload("res://fireball/fireball.tscn")
const SaveData = preload("res://save_data/save_data.gd")
const Item = preload("res://items/item.gd")
const Items = preload("res://items/items.gd")
const Inventory = preload("res://inventory/inventory.gd")

@onready var location = $Orchard
@onready var creature = $Creature
@onready var fireballs = $Fireballs
@onready var hud = $HUD
@onready var pause_menu = $PauseMenu
@onready var game_over_screen = $GameOverScreen

# Which saved world this is. Set this before adding the game to the tree.
var world_id: String

var inventory := Inventory.new()

var score = 0:
	set(value):
		score = value
		score_changed.emit(score)

# Everything counted over the life of this world. To add a stat, give it a
# starting value here and change it when something happens. It's saved and
# loaded along with the rest.
var stats = {
	items_collected = {},  # How many of each item, by ID.
	items_hit = {},  # The same, for items hit by fireballs.
	items_changed = {},  # Changed state while carried, by what they became.
	items_used = {},  # By item and action, like "CHERRY.eat".
	items_dropped = {},  # How many of each item, by ID.
	health_healed = 0,
	fireballs_fired = 0,
	damage_taken = 0,
	distance_traveled = 0.0,  # In pixels.
	seconds_played = 0.0,  # Not counting time paused.
}

# How many fireballs are flying right now.
var active_fireballs: int = 0:
	set(value):
		active_fireballs = value
		hud.set_fire_button_enabled(can_fire())

# This runs before the creature enters the tree, which is when it has to be put in
# place. If it's moved afterwards, the physics engine can think it's still at its
# old position for a moment, and collect an item that's there.
func _enter_tree() -> void:
	var state = SaveData.load_world_state(world_id)
	$Creature.position = state.get("creature_position", $Orchard.get_start_position())

func _ready() -> void:
	score_changed.connect(hud.set_score)
	creature.health_changed.connect(hud.set_health)
	creature.died.connect(_on_creature_died)
	creature.fire_requested.connect(_on_creature_fire_requested)
	creature.moved.connect(_on_creature_moved)
	location.item_collected.connect(_on_item_collected)
	location.item_hit.connect(_on_item_hit)
	hud.pause_pressed.connect(pause)
	pause_menu.resume_pressed.connect(resume)
	pause_menu.exit_pressed.connect(exit)
	pause_menu.action_pressed.connect(_on_item_action)
	pause_menu.drop_pressed.connect(_on_item_drop)
	game_over_screen.exit_pressed.connect(exit)
	$AutosaveTimer.timeout.connect(save_world)

	load_world()
	pause_menu.show_world_name(SaveData.get_world_name(world_id))
	hud.set_score(score)
	hud.set_health(creature.health)

# Show the world without anything happening in it, for behind the start screen.
# Call this before adding the game to the tree.
func freeze() -> void:
	process_mode = PROCESS_MODE_DISABLED
	$HUD.hide()

func _notification(what: int) -> void:
	# Nothing changes in a frozen world, so there's nothing to save.
	if process_mode == PROCESS_MODE_DISABLED:
		return
	match what:
		# The window is closing, or Android's back button is closing the app.
		# Phones can also close an app without warning once it's in the
		# background, so save as soon as it goes there.
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_APPLICATION_PAUSED:
			save_world()

func _process(delta: float) -> void:
	if creature.health > 0:
		stats.seconds_played += delta
		for item in inventory.advance(delta):
			_count_item(stats.items_changed, item.get_key())

# The pause menu listens for the same key to resume, because this script is
# frozen while the game is paused.
func _unhandled_input(event: InputEvent) -> void:
	if creature.health > 0 and event.is_action_pressed("pause"):
		pause()

# Pausing freezes everything except nodes whose Process Mode says otherwise,
# like the pause menu.
func pause() -> void:
	get_tree().paused = true
	pause_menu.clear_selection()
	pause_menu.show_inventory(inventory.get_stacks())
	pause_menu.show()
	save_world()

func resume() -> void:
	pause_menu.hide()
	get_tree().paused = false

# Leave this world. If the creature is alive, the player can come back later.
func exit() -> void:
	save_world()
	exit_requested.emit()

func save_world() -> void:
	SaveData.save_world_state(world_id, {
		score = score,
		health = creature.health,
		creature_position = creature.position,
		# Saved under this name since before they were called pickups.
		collectibles = location.get_pickups_state(),
		inventory = inventory.to_save(),
	})
	SaveData.save_world_stats(world_id, stats)
	SaveData.record_score(score)

# Anything missing from the save stays how a new world would have it. The creature's
# position is loaded in _enter_tree().
func load_world() -> void:
	var state = SaveData.load_world_state(world_id)
	score = state.get("score", score)
	creature.health = state.get("health", creature.health)
	location.restore_pickups(state.get("collectibles", []))
	inventory.restore(state.get("inventory", []))
	stats.merge(SaveData.load_world_stats(world_id), true)
	if state.is_empty():
		# Save a new world right away, so its items are the same next time.
		save_world()

func can_fire() -> bool:
	return active_fireballs < creature.max_fireballs

func clear_fireballs() -> void:
	for fireball in fireballs.get_children():
		fireball.queue_free()

func _on_item_collected(item: Item, points: int, damage: int) -> void:
	if creature.health == 0:
		return
	score += points
	# Count these before the damage, because dying saves the world.
	_count_item(stats.items_collected, item.get_key())
	# Anything harmful does its damage and is gone. The rest is kept. Add it
	# before the damage too, for the same reason.
	if damage == 0:
		inventory.add(item)
	stats.damage_taken += mini(damage, creature.health)
	creature.take_damage(damage)

# An action button was pressed for a carried item, from the pause menu.
func _on_item_action(action: String, key: String) -> void:
	var item := inventory.take(key)
	if item == null:
		return
	_count_item(stats.items_used, key + Items.ACTION_SEPARATOR + action)
	var effects: Dictionary = item.get_action(action).effects
	for effect in Items.EFFECTS:
		if effects.has(effect):
			_apply_effect(effect, effects[effect])
			if creature.health == 0:
				return  # Dying has already saved the world.
	pause_menu.show_inventory(inventory.get_stacks())
	# Save now, since the autosave doesn't run while paused.
	save_world()

# The Drop button was pressed for a carried item.
func _on_item_drop(key: String) -> void:
	var item := inventory.take(key)
	if item == null:
		return
	location.drop_item(item, creature.position, creature.facing_direction)
	_count_item(stats.items_dropped, key)
	pause_menu.show_inventory(inventory.get_stacks())
	save_world()

func _apply_effect(effect: String, amount: int) -> void:
	match effect:
		Items.HEAL:
			_heal(amount)
		Items.NOURISH:
			_nourish(amount)
		Items.DAMAGE:
			_hurt(amount)

func _heal(amount: int) -> void:
	var old_health: int = creature.health
	creature.heal(amount)
	stats.health_healed += creature.health - old_health

# TODO: Fill the creature's hunger instead, once there's a hunger system.
func _nourish(amount: int) -> void:
	_heal(amount)

func _hurt(amount: int) -> void:
	stats.damage_taken += mini(amount, creature.health)
	# Close the menu first if this is fatal, so the game over screen can be used.
	if amount >= creature.health:
		resume()
	creature.take_damage(amount)

func _on_item_hit(item_id: String) -> void:
	_count_item(stats.items_hit, item_id)

func _count_item(counts: Dictionary, item_id: String) -> void:
	counts[item_id] = counts.get(item_id, 0) + 1

func _on_creature_moved(distance: float) -> void:
	stats.distance_traveled += distance

func _on_creature_fire_requested(from_position: Vector2, direction: Vector2) -> void:
	if not can_fire():
		return
	var fireball = FIREBALL_SCENE.instantiate()
	fireball.position = from_position
	fireball.direction = direction
	# Fireballs remove themselves when they hit something or leave the screen.
	fireball.tree_exited.connect(_on_fireball_removed)
	fireballs.add_child(fireball)
	active_fireballs += 1
	stats.fireballs_fired += 1

func _on_fireball_removed() -> void:
	active_fireballs -= 1

func _on_creature_died() -> void:
	$AutosaveTimer.stop()
	SaveData.mark_world_dead(world_id)
	save_world()
	game_over_screen.show_score(score, SaveData.load_high_score())
	game_over_screen.show()
	clear_fireballs()
	location.hide_pickups()

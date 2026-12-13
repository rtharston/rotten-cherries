extends Node2D

# One playthrough of a world, until the creature dies. It continues from where
# the world was last saved, and saves it again when leaving or closing the game.

signal restart_requested
signal exit_requested
# The creature died, so this world is finished and the player wants another.
signal create_world_requested
signal score_changed(new_score: int)

const FIREBALL_SCENE = preload("res://fireball/fireball.tscn")
const SaveData = preload("res://save_data/save_data.gd")

@onready var location = $Orchard
@onready var creature = $Creature
@onready var fireballs = $Fireballs
@onready var hud = $HUD
@onready var pause_menu = $PauseMenu
@onready var game_over_screen = $GameOverScreen

# Which saved world this is. Set this before adding the game to the tree.
var world_id: String

var score = 0:
	set(value):
		score = value
		score_changed.emit(score)

# Everything counted over the life of this world. To add a stat, give it a
# starting value here and change it when something happens. It's saved and
# loaded along with the rest.
var stats = {
	items_collected = {},  # How many of each item, by name.
	items_hit = {},  # The same, for items hit by fireballs.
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
	pause_menu.restart_pressed.connect(restart)
	pause_menu.exit_pressed.connect(exit)
	game_over_screen.create_world_pressed.connect(create_world_requested.emit)

	creature.position = location.get_start_position()
	load_world()
	hud.set_score(score)
	hud.set_health(creature.health)

func _notification(what: int) -> void:
	match what:
		# The window is closing, or Android's back button is closing the app.
		# Phones can also close an app without warning once it's in the
		# background, so save as soon as it goes there.
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_APPLICATION_PAUSED:
			save_world()

func _process(delta: float) -> void:
	if creature.health > 0:
		stats.seconds_played += delta
	elif Input.is_action_just_pressed("restart"):
		create_world_requested.emit()

# The pause menu listens for the same key to resume, because this script is
# frozen while the game is paused.
func _unhandled_input(event: InputEvent) -> void:
	if creature.health > 0 and event.is_action_pressed("pause"):
		pause()

# Pausing freezes everything except nodes whose Process Mode says otherwise,
# like the pause menu.
func pause() -> void:
	get_tree().paused = true
	pause_menu.show()

func resume() -> void:
	pause_menu.hide()
	get_tree().paused = false

# Give up on this playthrough and start the same world over.
func restart() -> void:
	SaveData.reset_world(world_id)
	restart_requested.emit()

# Leave this world, to come back to later.
func exit() -> void:
	save_world()
	exit_requested.emit()

func save_world() -> void:
	SaveData.save_world_state(world_id, {
		score = score,
		health = creature.health,
		creature_position = creature.position,
		collectibles = location.get_collectibles_state(),
	})
	SaveData.save_world_stats(world_id, stats)
	SaveData.record_score(score)

# Anything missing from the save stays how a new world would have it.
func load_world() -> void:
	var state = SaveData.load_world_state(world_id)
	score = state.get("score", score)
	creature.health = state.get("health", creature.health)
	creature.position = state.get("creature_position", creature.position)
	location.restore_collectibles(state.get("collectibles", []))
	stats.merge(SaveData.load_world_stats(world_id), true)

func can_fire() -> bool:
	return active_fireballs < creature.max_fireballs

func clear_fireballs() -> void:
	for fireball in fireballs.get_children():
		fireball.queue_free()

func _on_item_collected(item_name: String, points: int, damage: int) -> void:
	if creature.health == 0:
		return
	score += points
	# Count these before the damage, because dying saves the world.
	_count_item(stats.items_collected, item_name)
	stats.damage_taken += mini(damage, creature.health)
	creature.take_damage(damage)

func _on_item_hit(item_name: String) -> void:
	_count_item(stats.items_hit, item_name)

func _count_item(counts: Dictionary, item_name: String) -> void:
	counts[item_name] = counts.get(item_name, 0) + 1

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
	SaveData.mark_world_dead(world_id)
	save_world()
	game_over_screen.show_score(score, SaveData.load_high_score())
	game_over_screen.show()
	clear_fireballs()
	location.hide_collectibles()

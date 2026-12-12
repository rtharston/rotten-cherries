extends Node2D

# One playthrough, from full health until the creature dies.

signal restart_requested
signal score_changed(new_score: int)

const FIREBALL_SCENE = preload("res://fireball/fireball.tscn")

@onready var location = $Orchard
@onready var creature = $Creature
@onready var fireballs = $Fireballs
@onready var hud = $HUD
@onready var pause_menu = $PauseMenu
@onready var game_over_screen = $GameOverScreen

var score = 0:
	set(value):
		score = value
		score_changed.emit(score)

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
	location.item_collected.connect(_on_item_collected)
	hud.pause_pressed.connect(pause)
	pause_menu.resume_pressed.connect(resume)
	pause_menu.restart_pressed.connect(restart_requested.emit)
	game_over_screen.restart_pressed.connect(restart_requested.emit)

	creature.position = location.get_start_position()
	hud.set_score(score)
	hud.set_health(creature.health)

func _process(_delta: float) -> void:
	if creature.health == 0 and Input.is_action_just_pressed("restart"):
		restart_requested.emit()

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

func can_fire() -> bool:
	return active_fireballs < creature.max_fireballs

func clear_fireballs() -> void:
	for fireball in fireballs.get_children():
		fireball.queue_free()

func _on_item_collected(points: int, damage: int) -> void:
	if creature.health == 0:
		return
	score += points
	creature.take_damage(damage)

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

func _on_fireball_removed() -> void:
	active_fireballs -= 1

func _on_creature_died() -> void:
	game_over_screen.show_score(score)
	game_over_screen.show()
	clear_fireballs()
	location.hide_collectibles()

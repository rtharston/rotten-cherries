extends Node2D

# One playthrough, from full health until the creature dies.

signal restart_requested
signal score_changed(new_score: int)

const FIREBALL_SCENE = preload("res://fireball/fireball.tscn")

@onready var location = $Orchard
@onready var creature = $Creature
@onready var fireballs = $Fireballs
@onready var hud = $HUD

var score = 0:
	set(value):
		score = value
		score_changed.emit(score)

func _ready() -> void:
	score_changed.connect(hud.set_score)
	creature.health_changed.connect(hud.set_health)
	creature.died.connect(_on_creature_died)
	creature.fire_requested.connect(_on_creature_fire_requested)
	location.item_collected.connect(_on_item_collected)

	creature.position = location.get_start_position()
	hud.set_score(score)
	hud.set_health(creature.health)

func _process(_delta: float) -> void:
	if creature.health == 0 and Input.is_action_just_pressed("restart"):
		restart_requested.emit()

func clear_fireballs() -> void:
	for fireball in fireballs.get_children():
		fireball.queue_free()

func _on_item_collected(points: int, damage: int) -> void:
	if creature.health == 0:
		return
	score += points
	creature.take_damage(damage)

func _on_creature_fire_requested(from_position: Vector2, direction: Vector2) -> void:
	# Only one fireball at a time: a new shot replaces the old one.
	clear_fireballs()
	var fireball = FIREBALL_SCENE.instantiate()
	fireball.position = from_position
	fireball.direction = direction
	fireballs.add_child(fireball)

func _on_creature_died() -> void:
	# TODO: add an end screen
	hud.show_restart_button()
	clear_fireballs()
	location.hide_collectibles()

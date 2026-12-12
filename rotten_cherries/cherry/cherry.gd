extends Area2D

signal collected(points: int, damage: int)
signal hit_by_fireball

var is_good: bool = true

const good_cherry_texture = preload("res://cherry/cherry.png")
const rotten_cherry_texture = preload("res://cherry/rotten_cherry.png")

@onready var screen_size := get_viewport_rect().size

func _ready() -> void:
	# The collision mask in cherry.tscn only lets the creature (a body)
	# and fireballs (areas) trigger these.
	body_entered.connect(_on_creature_entered)
	area_entered.connect(_on_fireball_entered)

func set_is_good(new_value: bool) -> void:
	is_good = new_value
	if is_good:
		$Sprite2D.texture = good_cherry_texture
	else:
		$Sprite2D.texture = rotten_cherry_texture

func randomize_position() -> void:
	position = screen_size * Vector2(randf(), randf())

func _on_creature_entered(_body: Node2D) -> void:
	if is_good:
		collected.emit(1, 0)
	else:
		collected.emit(0, 1)

func _on_fireball_entered(_area: Area2D) -> void:
	hit_by_fireball.emit()

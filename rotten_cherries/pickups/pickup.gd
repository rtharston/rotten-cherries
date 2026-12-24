extends Area2D

# An item lying in the world, which the creature can pick up.

signal collected(points: int, damage: int)
signal hit_by_fireball

const Items = preload("res://items/items.gd")
const Item = preload("res://items/item.gd")
const Places = preload("res://items/places.gd")

# The drawings are all different sizes, so each one is scaled to fit in a
# square this many pixels wide, and its collision box is fitted to it.
const DISPLAY_SIZE = 45.0

# Which item is lying here.
var item := Item.new()
# Where it is, from places.cfg, which affects how fast it changes state.
var place := Places.GROUND
# The creature put this here from its inventory. It's worth no points, and isn't
# replaced by another when it's gone.
var was_dropped := false

@onready var screen_size := get_viewport_rect().size
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	# The collision mask in pickup.tscn only lets the creature (a body) and
	# fireballs (areas) trigger these.
	body_entered.connect(_on_creature_entered)
	area_entered.connect(_on_fireball_entered)
	# Every pickup needs its own shape, since each one is resized to fit its
	# picture.
	collision_shape.shape = RectangleShape2D.new()

# This doesn't run while the game is paused, so nothing changes then.
func _process(delta: float) -> void:
	if item.advance(delta, place):
		_update_texture()

# Turn this into a "new" pickup of the given item, ready to be placed.
func set_new_item(id: String) -> void:
	item = Item.new(id)
	_update_texture()

func randomize_position() -> void:
	position = screen_size * Vector2(randf(), randf())

func get_state() -> Dictionary:
	var state := item.to_save()
	state.position = position
	if was_dropped:
		state.was_dropped = true
	return state

func restore_state(state: Dictionary) -> void:
	item = Item.from_save(state)
	was_dropped = state.get("was_dropped", false)
	# The screen may be smaller than when this was saved, so keep it reachable.
	position = state.position.clamp(Vector2.ZERO, screen_size)
	_update_texture()

func _update_texture() -> void:
	var texture := item.get_texture()
	sprite.texture = texture
	var texture_size := texture.get_size()
	sprite.scale = Vector2.ONE * (DISPLAY_SIZE / maxf(texture_size.x, texture_size.y))
	collision_shape.shape.size = texture_size * sprite.scale

func _on_creature_entered(_body: Node2D) -> void:
	collected.emit(0 if was_dropped else item.get_points(), item.get_touch_damage())

func _on_fireball_entered(_area: Area2D) -> void:
	hit_by_fireball.emit()

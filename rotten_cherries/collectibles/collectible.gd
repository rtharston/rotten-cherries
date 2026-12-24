extends Area2D

# Something lying around that the creature can pick up. Each one is one of the
# items in items.cfg, which says what it looks like and does. Items that need
# extra behavior get it here (see the cherry, which can be rotten).

signal collected(points: int, damage: int)
signal hit_by_fireball

const Items = preload("res://collectibles/items.gd")
# A rotten cherry is saved as a cherry that's rotten, but stats count it under
# its own ID.
const ROTTEN_CHERRY_TEXTURE = preload("res://collectibles/art/rotten_cherry.png")

# The drawings are all different sizes, so each one is scaled to fit in a
# square this many pixels wide, and its collision box is fitted to it.
const DISPLAY_SIZE = 45.0

@export var good_cherries_out_of_10 = 7

var type: String = Items.CHERRY_ID  # An ID from items.cfg.
# Only cherries can be rotten.
var is_rotten: bool = false

@onready var screen_size := get_viewport_rect().size
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	# The collision mask in collectible.tscn only lets the creature (a body)
	# and fireballs (areas) trigger these.
	body_entered.connect(_on_creature_entered)
	area_entered.connect(_on_fireball_entered)
	# Every collectible needs its own shape, since each one is resized to fit
	# its picture.
	collision_shape.shape = RectangleShape2D.new()

# Turn this into a "new" item of the given type, ready to be placed.
func set_type(new_type: String) -> void:
	type = new_type
	is_rotten = type == Items.CHERRY_ID and randi_range(1, 10) > good_cherries_out_of_10
	_update_texture()

func randomize_position() -> void:
	position = screen_size * Vector2(randf(), randf())

# What this counts as in the stats. Rotten cherries are counted separately.
func get_item_id() -> String:
	return Items.ROTTEN_CHERRY_ID if is_rotten else type

# Items are saved by ID, so old saves still work if the list in items.cfg is
# reordered.
func get_state() -> Dictionary:
	return { type = type, is_rotten = is_rotten, position = position }

func restore_state(state: Dictionary) -> void:
	# An ID that no item has, like one from a removed item, gives a cherry.
	type = state.type if Items.has_item(state.type) else Items.CHERRY_ID
	is_rotten = state.is_rotten
	# The screen may be smaller than when this was saved, so keep it reachable.
	position = state.position.clamp(Vector2.ZERO, screen_size)
	_update_texture()

func _update_texture() -> void:
	var texture: Texture2D = ROTTEN_CHERRY_TEXTURE if is_rotten else Items.get_item(type).texture
	sprite.texture = texture
	var texture_size := texture.get_size()
	sprite.scale = Vector2.ONE * (DISPLAY_SIZE / maxf(texture_size.x, texture_size.y))
	collision_shape.shape.size = texture_size * sprite.scale

func _on_creature_entered(_body: Node2D) -> void:
	if is_rotten:
		collected.emit(0, 1)
	else:
		var item := Items.get_item(type)
		collected.emit(item.points, item.damage)

func _on_fireball_entered(_area: Area2D) -> void:
	hit_by_fireball.emit()

extends Area2D

# Something lying around that the creature can pick up. Each one has a type,
# and ITEMS below says what each type looks like and does. Types that need
# extra behavior get it here (see the cherry, which can be rotten).

signal collected(points: int, damage: int)
signal hit_by_fireball

enum Type { CHERRY, STICK, STONE, PINECONE, ACORN, SHELL, MARBLE }

# Everything about each type, from most to least common.
#   points: added to the score when collected.
#   damage: taken from the creature's health when collected.
#   weight: how likely this type is to show up, compared with the others.
#     A type with weight 20 shows up twice as often as one with weight 10.
const ITEMS = {
	Type.CHERRY:   { texture = preload("res://collectibles/art/cherry.png"),   points = 1,  damage = 0, weight = 40 },
	Type.STICK:    { texture = preload("res://collectibles/art/stick.png"),    points = 2,  damage = 0, weight = 20 },
	Type.STONE:    { texture = preload("res://collectibles/art/stone.png"),    points = 3,  damage = 0, weight = 15 },
	Type.PINECONE: { texture = preload("res://collectibles/art/pinecone.png"), points = 0,  damage = 1, weight = 10 },
	Type.ACORN:    { texture = preload("res://collectibles/art/acorn.png"),    points = 5,  damage = 0, weight = 8 },
	Type.SHELL:    { texture = preload("res://collectibles/art/shell.png"),    points = 8,  damage = 0, weight = 5 },
	Type.MARBLE:   { texture = preload("res://collectibles/art/marble.png"),   points = 13, damage = 0, weight = 2 },
}
const ROTTEN_CHERRY_TEXTURE = preload("res://collectibles/art/rotten_cherry.png")

# The drawings are all different sizes, so each one is scaled to fit in a
# square this many pixels wide, and its collision box is fitted to it.
const DISPLAY_SIZE = 45.0

@export var good_cherries_out_of_10 = 7

var type: Type = Type.CHERRY
# Only cherries can be rotten.
var is_rotten: bool = false

@onready var screen_size := get_viewport_rect().size
@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

# Picks a type at random, using each type's weight in ITEMS.
static func random_type() -> Type:
	var total_weight := 0
	for item in ITEMS.values():
		total_weight += item.weight
	var roll := randi_range(1, total_weight)
	for item_type in ITEMS:
		roll -= ITEMS[item_type].weight
		if roll <= 0:
			return item_type
	return Type.CHERRY  # Only reached if ITEMS is empty.

func _ready() -> void:
	# The collision mask in collectible.tscn only lets the creature (a body)
	# and fireballs (areas) trigger these.
	body_entered.connect(_on_creature_entered)
	area_entered.connect(_on_fireball_entered)
	# Every collectible needs its own shape, since each one is resized to fit
	# its picture.
	collision_shape.shape = RectangleShape2D.new()

# Turn this into a "new" item of the given type, ready to be placed.
func set_type(new_type: Type) -> void:
	type = new_type
	is_rotten = type == Type.CHERRY and randi_range(1, 10) > good_cherries_out_of_10
	_update_texture()

func randomize_position() -> void:
	position = screen_size * Vector2(randf(), randf())

# What this counts as in the stats. Rotten cherries are counted separately.
func get_item_name() -> String:
	return "ROTTEN_CHERRY" if is_rotten else Type.find_key(type)

# Types are saved by name, so old saves still work if the list is reordered.
func get_state() -> Dictionary:
	return { type = Type.find_key(type), is_rotten = is_rotten, position = position }

func restore_state(state: Dictionary) -> void:
	type = Type.get(state.type, Type.CHERRY)
	is_rotten = state.is_rotten
	# The screen may be smaller than when this was saved, so keep it reachable.
	position = state.position.clamp(Vector2.ZERO, screen_size)
	_update_texture()

func _update_texture() -> void:
	var texture: Texture2D = ROTTEN_CHERRY_TEXTURE if is_rotten else ITEMS[type].texture
	sprite.texture = texture
	var texture_size := texture.get_size()
	sprite.scale = Vector2.ONE * (DISPLAY_SIZE / maxf(texture_size.x, texture_size.y))
	collision_shape.shape.size = texture_size * sprite.scale

func _on_creature_entered(_body: Node2D) -> void:
	if is_rotten:
		collected.emit(0, 1)
	else:
		collected.emit(ITEMS[type].points, ITEMS[type].damage)

func _on_fireball_entered(_area: Area2D) -> void:
	hit_by_fireball.emit()

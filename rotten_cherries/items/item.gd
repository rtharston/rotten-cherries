extends RefCounted

# One particular item: which kind it is, and what has happened to it. What each
# kind is like is in items.cfg. Wherever an item is (lying in the world, and
# later in the inventory), this is what it is.

const Items = preload("res://items/items.gd")

var id: String  # An ID from items.cfg.
# "" when normal, or one of Items.STATES, like a rotten cherry's "ROTTEN".
var state: String

# An ID that no item has, like one from a removed item, gives a cherry. A state
# the item doesn't have gives its normal one. The state is checked after the ID,
# so an unknown rotten food becomes a rotten cherry, on purpose.
func _init(item_id := Items.CHERRY_ID, item_state := "") -> void:
	id = item_id if Items.has_item(item_id) else Items.CHERRY_ID
	state = item_state if Items.has_state(id, item_state) else ""

func get_texture() -> Texture2D:
	return Items.get_values(id, state).texture

func get_points() -> int:
	return Items.get_values(id, state).points

func get_damage() -> int:
	return Items.get_values(id, state).damage

# Like CHERRY or CHERRY:ROTTEN. Stats count items by this.
func get_key() -> String:
	return Items.key_for(id, state)

# What to save. The ID is saved as "type", which is what existing saves use.
func to_save() -> Dictionary:
	return { type = id, state = state }

static func from_save(saved: Dictionary) -> RefCounted:
	return new(saved.type, saved.get("state", ""))

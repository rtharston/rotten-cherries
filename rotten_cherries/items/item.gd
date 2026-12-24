extends RefCounted

# One particular item: which kind it is, and what has happened to it. What each
# kind is like is in items.cfg. Wherever an item is (lying in the world, and
# later in the inventory), this is what it is.

const Items = preload("res://items/items.gd")

var id: String  # An ID from items.cfg.
var is_rotten: bool  # Like a rotten cherry. Only some items can rot.

# An ID that no item has, like one from a removed item, gives a cherry.
func _init(item_id := Items.CHERRY_ID, rotten := false) -> void:
	id = item_id if Items.has_item(item_id) else Items.CHERRY_ID
	is_rotten = rotten and Items.can_rot(id)

func get_texture() -> Texture2D:
	var item := Items.get_item(id)
	return item.rotten_texture if is_rotten else item.texture

func get_points() -> int:
	var item := Items.get_item(id)
	return item.rotten_points if is_rotten else item.points

func get_damage() -> int:
	var item := Items.get_item(id)
	return item.rotten_damage if is_rotten else item.damage

# What this counts as in the stats. Rotten items are counted separately.
func get_stat_id() -> String:
	return Items.ROTTEN_PREFIX + id if is_rotten else id

# The names "type" and "is_rotten" are what existing saves use.
func get_state() -> Dictionary:
	return { type = id, is_rotten = is_rotten }

static func from_state(state: Dictionary) -> RefCounted:
	return new(state.type, state.is_rotten)

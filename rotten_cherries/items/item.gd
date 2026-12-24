extends RefCounted

# One particular item: which kind it is, and what has happened to it. What each
# kind is like is in items.cfg. Wherever an item is (lying in the world, and
# later in the inventory), this is what it is.

const Items = preload("res://items/items.gd")
const Places = preload("res://items/places.gd")

var id: String  # An ID from items.cfg.
# "" when normal, or one of Items.STATES, like a rotten cherry's "ROTTEN".
var state: String
# For each state this item will change into: how long that takes ("after") and
# how far along it is ("elapsed"), both in seconds at normal speed.
var timers := {}

# An ID that no item has, like one from a removed item, gives a cherry. A state
# the item doesn't have gives its normal one. The state is checked after the ID,
# so an unknown rotten food becomes a rotten cherry, on purpose.
func _init(item_id := Items.CHERRY_ID, item_state := "") -> void:
	id = item_id if Items.has_item(item_id) else Items.CHERRY_ID
	state = item_state if Items.has_state(id, item_state) else ""
	# Only a normal item changes state. Each one gets its own random time.
	if state == "":
		var item_timers := Items.get_timers(id)
		for next_state in item_timers:
			var timer: Dictionary = item_timers[next_state]
			var after: float = timer.after_seconds * randf_range(1.0 - timer.vary, 1.0 + timer.vary)
			timers[next_state] = { after = after, elapsed = 0.0 }

# Let time pass for an item in this place. Returns true if it changed state.
func advance(seconds: float, place: String) -> bool:
	for next_state in timers:
		var timer: Dictionary = timers[next_state]
		timer.elapsed += seconds * Places.get_speed(place, next_state)
		if timer.elapsed >= timer.after:
			state = next_state
			timers = {}
			return true
	return false

func get_display_name() -> String:
	return Items.get_values(id, state).name

func get_texture() -> Texture2D:
	return Items.get_values(id, state).texture

func get_points() -> int:
	return Items.get_values(id, state).points

func get_touch_damage() -> int:
	return Items.get_values(id, state).touch_damage

# The names of the actions this item has, like "eat".
func get_actions() -> Array:
	return Items.get_values(id, state).actions.keys()

# The title and effects of one of its actions.
func get_action(action: String) -> Dictionary:
	return Items.get_values(id, state).actions[action]

# How close it is to changing state: 0 is not at all, or it never will.
func get_change_progress() -> float:
	var progress := 0.0
	for timer in timers.values():
		progress = maxf(progress, timer.elapsed / timer.after)
	return progress

# Like CHERRY or CHERRY:ROTTEN. Stats count items by this.
func get_key() -> String:
	return Items.key_for(id, state)

# What to save. The ID is saved as "type", which is what existing saves use.
func to_save() -> Dictionary:
	return { type = id, state = state, timers = timers.duplicate(true) }

# Anything without a saved timer, like an item from an older save, keeps the new
# one it was just given.
static func from_save(saved: Dictionary) -> RefCounted:
	var item = new(saved.type, saved.get("state", ""))
	var saved_timers: Dictionary = saved.get("timers", {})
	for next_state in item.timers:
		if saved_timers.has(next_state):
			item.timers[next_state] = saved_timers[next_state].duplicate()
	return item

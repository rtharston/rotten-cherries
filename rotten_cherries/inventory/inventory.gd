extends RefCounted

# The items the creature is carrying. Each one is kept separately, not just
# counted, because they can change state at different times.

const Items = preload("res://items/items.gd")
const Item = preload("res://items/item.gd")
const Places = preload("res://items/places.gd")

var _items := []

func add(item: Item) -> void:
	_items.append(item)

# Remove one item of this kind, like "CHERRY:ROTTEN", and return it, or null if
# there's none. It picks the one closest to changing state.
func take(key: String) -> Item:
	var best: Item = null
	for item in _items:
		if item.get_key() == key and (best == null or item.get_change_progress() > best.get_change_progress()):
			best = item
	if best != null:
		_items.erase(best)
	return best

# Let time pass for everything carried. Returns the items that changed state.
func advance(seconds: float) -> Array:
	return _items.filter(func(item): return item.advance(seconds, Places.INVENTORY))

# One entry for each kind of item carried, like { item, count }, in the order of
# items.cfg. A state, like a rotten cherry, is its own kind.
func get_stacks() -> Array:
	var by_key := {}
	for item in _items:
		var key: String = item.get_key()
		if not by_key.has(key):
			by_key[key] = { item = item, count = 0 }
		by_key[key].count += 1
	var stacks := []
	for id in Items.get_ids():
		for state in [""] + Items.STATES:
			var key := Items.key_for(id, state)
			if by_key.has(key):
				stacks.append(by_key[key])
	return stacks

func to_save() -> Array:
	return _items.map(func(item): return item.to_save())

func restore(saved: Array) -> void:
	_items = saved.map(func(item_save): return Item.from_save(item_save))

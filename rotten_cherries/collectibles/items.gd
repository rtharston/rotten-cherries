extends RefCounted

# Reads the list of items from items.cfg, which explains what each value means.

const PATH = "res://collectibles/items.cfg"
const NUMBERS = ["points", "damage", "weight"]
# Used by the code, so items.cfg has to have it.
const CHERRY_ID = "CHERRY"
# Stats count rotten cherries under this, so no item can use it.
const ROTTEN_CHERRY_ID = "ROTTEN_CHERRY"

# Each item by its ID, in the file's order. Filled in by load_items().
static var _items := {}

# The item with this ID, with its texture (loaded), points, damage and weight.
static func get_item(id: String) -> Dictionary:
	_load_if_needed()
	return _items[id]

static func has_item(id: String) -> bool:
	_load_if_needed()
	return _items.has(id)

# Picks an item at random, using each one's weight.
static func random_id() -> String:
	_load_if_needed()
	var total_weight := 0
	for item in _items.values():
		total_weight += item.weight
	var roll := randi_range(1, total_weight)
	for id in _items:
		roll -= _items[id].weight
		if roll <= 0:
			return id
	return CHERRY_ID

static func _load_if_needed() -> void:
	if _items.is_empty():
		load_items()

# Reads the file and returns what's wrong with it, one line for each problem. It's
# fine if the list is empty. Items with problems are left out.
static func load_items(path := PATH) -> PackedStringArray:
	_items = {}
	var problems := PackedStringArray()
	var config := ConfigFile.new()
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty() or config.parse(text) != OK:
		problems.append("%s is missing or can't be read. Check for a missing quote or bracket." % path)
		return problems

	# ConfigFile silently merges sections with the same ID, so look for those.
	var seen := {}
	for line in text.split("\n"):
		line = line.strip_edges()
		if line.begins_with("[") and line.contains("]"):
			var id := line.substr(1, line.find("]") - 1)
			if seen.has(id):
				problems.append("[%s] is in the file twice." % id)
			seen[id] = true

	var valid_id := RegEx.create_from_string("^[A-Z0-9_]+$")
	var total_weight := 0
	for id in config.get_sections():
		var found := PackedStringArray()
		if valid_id.search(id) == null:
			found.append("[%s] should only use capital letters, numbers and _." % id)
		if id == ROTTEN_CHERRY_ID:
			found.append("[%s] is already used for rotten cherries." % id)
		for key in config.get_section_keys(id):
			if key != "texture" and key not in NUMBERS:
				found.append("[%s] has an unknown value: %s" % [id, key])
		var item := {}
		for key in NUMBERS:
			var value = config.get_value(id, key, -1)
			if value is int and value >= 0:
				item[key] = value
			else:
				found.append("[%s] needs %s to be a whole number, 0 or more." % [id, key])
		var texture_path = config.get_value(id, "texture", "")
		if texture_path is String and ResourceLoader.exists(texture_path, "Texture2D"):
			item.texture = load(texture_path)
		else:
			found.append("[%s] needs texture to be the path of a picture." % id)

		if found.is_empty():
			_items[id] = item
			total_weight += item.weight
		problems.append_array(found)

	if not _items.has(CHERRY_ID):
		problems.append("There has to be a working [%s] item." % CHERRY_ID)
	if total_weight == 0:
		problems.append("At least one item needs a weight above 0.")
	return problems

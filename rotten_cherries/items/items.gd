extends RefCounted

# Reads the list of items from items.cfg, which explains what each value means.

const PATH = "res://items/items.cfg"
const NUMBERS = ["points", "damage"]
# Things that can be done with a carried item, each optional. The value in
# items.cfg is a number, and game.gd says what each action does with it.
const EAT = "eat"
const ACTIONS = [EAT]
# A state's section can also say what makes a normal item change into it. So far
# that's only a timer: after_seconds, and vary to make it random.
const TRIGGER_KEYS = ["after_seconds", "vary"]
# Every state an item can be in besides its normal one. A state has its own
# section, like [CHERRY:ROTTEN].
const ROTTEN = "ROTTEN"
const STATES = [ROTTEN]
# Goes between an ID and a state. IDs can't contain it.
const SEPARATOR = ":"
# Used by the code, so items.cfg has to have it.
const CHERRY_ID = "CHERRY"

# Each item by its ID, in the file's order. Filled in by load_items().
static var _items := {}

# The name for an item in a state, like CHERRY:ROTTEN, or just the ID if the
# state is "" (normal). items.cfg and stats both use these names.
static func key_for(id: String, state: String) -> String:
	return id if state == "" else id + SEPARATOR + state

# The name, texture, points and damage of the item in that state.
static func get_values(id: String, state := "") -> Dictionary:
	_load_if_needed()
	return _items[id].states[state]

# Every item's ID, in the order of items.cfg.
static func get_ids() -> Array:
	_load_if_needed()
	return _items.keys()

static func has_item(id: String) -> bool:
	_load_if_needed()
	return _items.has(id)

static func has_state(id: String, state: String) -> bool:
	_load_if_needed()
	return _items.has(id) and _items[id].states.has(state)

# The states this item changes into after a while, each with after_seconds and
# vary.
static func get_timers(id: String) -> Dictionary:
	_load_if_needed()
	var timers := {}
	for state in _items[id].states:
		var values: Dictionary = _items[id].states[state]
		if values.has("after_seconds"):
			timers[state] = { after_seconds = values.after_seconds, vary = values.vary }
	return timers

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
# fine if the list is empty. Items and states with problems are left out.
static func load_items(path := PATH) -> PackedStringArray:
	_items = {}
	var problems := PackedStringArray()
	var config := ConfigFile.new()
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty() or config.parse(text) != OK:
		problems.append("%s is missing or can't be read. Check for a missing quote or bracket." % path)
		return problems

	section_names(text, problems)  # Reports any that are there twice.

	var valid_id := RegEx.create_from_string("^[A-Z0-9_]+$")
	var total_weight := 0
	var state_sections := PackedStringArray()
	for id in config.get_sections():
		if id.contains(SEPARATOR):
			state_sections.append(id)  # Read once all the items are known.
			continue
		var found := PackedStringArray()
		if valid_id.search(id) == null:
			found.append("[%s] should only use capital letters, numbers and _." % id)
		var values := _read_values(config, id, ["weight"], found)
		var weight = config.get_value(id, "weight", -1)
		if found.is_empty():
			_items[id] = { weight = weight, states = { "": values } }
			total_weight += weight
		problems.append_array(found)

	for section in state_sections:
		var id := section.get_slice(SEPARATOR, 0)
		var state := section.substr(id.length() + 1)
		var found := PackedStringArray()
		if not config.has_section(id):
			found.append("[%s] has no [%s] item to go with it." % [section, id])
		if state not in STATES:
			found.append("[%s] has an unknown state. States are: %s" % [section, ", ".join(STATES)])
		var values := _read_values(config, section, [], found, TRIGGER_KEYS)
		_read_trigger(config, section, values, found)
		if found.is_empty() and _items.has(id):
			_items[id].states[state] = values
		problems.append_array(found)

	# An unknown rotten item loads as a rotten cherry, so both of these are needed.
	if not _items.has(CHERRY_ID) or not _items[CHERRY_ID].states.has(ROTTEN):
		problems.append("There has to be a working [%s] and [%s]." % [CHERRY_ID, key_for(CHERRY_ID, ROTTEN)])
	if total_weight == 0:
		problems.append("At least one item needs a weight above 0.")
	return problems

# The names of the [sections] in a config file's text, in order. ConfigFile
# silently merges sections with the same name, so those are added to problems.
static func section_names(text: String, problems: PackedStringArray) -> PackedStringArray:
	var names := PackedStringArray()
	for line in text.split("\n"):
		line = line.strip_edges()
		if line.begins_with("[") and line.contains("]"):
			var section := line.substr(1, line.find("]") - 1)
			if section in names:
				problems.append("[%s] is in the file twice." % section)
			else:
				names.append(section)
	return names

# Adds a state's timer to values, if it has one.
static func _read_trigger(config: ConfigFile, section: String, values: Dictionary, found: PackedStringArray) -> void:
	if not config.has_section_key(section, "after_seconds"):
		if config.has_section_key(section, "vary"):
			found.append("[%s] has vary without after_seconds." % section)
		return
	var seconds = config.get_value(section, "after_seconds")
	var vary = config.get_value(section, "vary", 0)
	if (seconds is int or seconds is float) and seconds > 0:
		values.after_seconds = seconds
	else:
		found.append("[%s] needs after_seconds to be a number above 0." % section)
	if (vary is int or vary is float) and vary >= 0 and vary < 1:
		values.vary = vary
	else:
		found.append("[%s] needs vary to be a number from 0 up to, but not including, 1." % section)

# The name for a section without one: the state and then the ID, so
# [CHERRY:ROTTEN] is "Rotten cherry".
static func _default_name(section: String) -> String:
	var words := Array(section.split(SEPARATOR))
	words.reverse()
	var text := " ".join(words).replace("_", " ").to_lower()
	return text.left(1).to_upper() + text.substr(1)

# Reads the name, texture and numbers of one section, adding any problems to found.
# extra_numbers are the numbers this section needs besides NUMBERS.
static func _read_values(config: ConfigFile, section: String, extra_numbers: Array, found: PackedStringArray, other_keys := []) -> Dictionary:
	var numbers := NUMBERS + extra_numbers
	for key in config.get_section_keys(section):
		if key != "name" and key != "texture" and key not in numbers and key not in ACTIONS and key not in other_keys:
			found.append("[%s] has an unknown value: %s" % [section, key])
	var values := {}
	for key in numbers:
		var value = config.get_value(section, key, -1)
		if value is int and value >= 0:
			values[key] = value
		else:
			found.append("[%s] needs %s to be a whole number, 0 or more." % [section, key])
	for action in ACTIONS:
		if config.has_section_key(section, action):
			var value = config.get_value(section, action)
			if value is int:
				values[action] = value
			else:
				found.append("[%s] needs %s to be a whole number." % [section, action])
	var display_name = config.get_value(section, "name", _default_name(section))
	if display_name is String and display_name != "":
		values.name = display_name
	else:
		found.append("[%s] needs name to be text in quotes, or to be left out." % section)
	var texture_path = config.get_value(section, "texture", "")
	if texture_path is String and ResourceLoader.exists(texture_path, "Texture2D"):
		values.texture = load(texture_path)
	else:
		found.append("[%s] needs texture to be the path of a picture." % section)
	return values

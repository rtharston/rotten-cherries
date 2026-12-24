extends RefCounted

# Reads places.cfg, which says how fast items change state in each place.

const Items = preload("res://items/items.gd")

const PATH = "res://items/places.cfg"
# Used by the code, so places.cfg has to have them.
const GROUND = "GROUND"
const INVENTORY = "INVENTORY"

# Each place's speeds by state name. Filled in by load_places().
static var _places := {}

# How fast the timer for this state runs in this place.
static func get_speed(place: String, state: String) -> float:
	if _places.is_empty():
		load_places()
	return _places[place].get(state, 1.0)

# Reads the file and returns what's wrong with it, one line for each problem.
static func load_places(path := PATH) -> PackedStringArray:
	_places = {}
	var problems := PackedStringArray()
	var config := ConfigFile.new()
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty() or config.parse(text) != OK:
		problems.append("%s is missing or can't be read. Check for a missing quote or bracket." % path)
		return problems

	# ConfigFile drops sections with nothing in them, so find them in the text.
	for place in Items.section_names(text, problems):
		_places[place] = {}
		if not config.has_section(place):
			continue
		for state in config.get_section_keys(place):
			var speed = config.get_value(place, state)
			if state not in Items.STATES:
				problems.append("[%s] has an unknown state: %s. States are: %s" % [place, state, ", ".join(Items.STATES)])
			elif (speed is int or speed is float) and speed >= 0:
				_places[place][state] = speed
			else:
				problems.append("[%s] needs %s to be a number, 0 or more." % [place, state])

	for place in [GROUND, INVENTORY]:
		if not _places.has(place):
			problems.append("There has to be a [%s] place." % place)
	return problems

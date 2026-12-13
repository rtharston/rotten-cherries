extends RefCounted

# Reads and writes everything that's kept between sessions:
#
#   user://high_score.cfg          the best score from any world
#   user://settings.cfg            which world was loaded most recently
#   user://worlds/<id>/world.cfg   facts about the world, like its name and if
#                                  it's dead, and its stats
#   user://worlds/<id>/state.dat   how things were when it was last played
#
# The high score is outside the worlds so it survives a world being deleted.
# A world with no state.dat is brand new, or was reset. Dead worlds keep theirs,
# so how they ended isn't lost.

const HIGH_SCORE_PATH = "user://high_score.cfg"
const SETTINGS_PATH = "user://settings.cfg"
const WORLDS_DIR = "user://worlds"
# Raise this if the save format changes, so old worlds can be recognized.
const WORLD_VERSION = 1

static func load_high_score() -> int:
	var config := ConfigFile.new()
	config.load(HIGH_SCORE_PATH)  # If there's no file yet, the default is used.
	return config.get_value("scores", "high_score", 0)

# Only saves the score if it beats the old high score.
static func record_score(score: int) -> void:
	if score <= load_high_score():
		return
	var config := ConfigFile.new()
	config.set_value("scores", "high_score", score)
	_check(config.save(HIGH_SCORE_PATH), HIGH_SCORE_PATH)

static func save_last_world(world_id: String) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)  # Keep any other settings.
	config.set_value("worlds", "last_world", world_id)
	_check(config.save(SETTINGS_PATH), SETTINGS_PATH)

# The most recently loaded world, or "" if it's missing or dead.
static func get_world_to_resume() -> String:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	var world_id: String = config.get_value("worlds", "last_world", "")
	if world_id not in get_world_ids() or is_world_dead(world_id):
		return ""
	return world_id

# Each world's folder name is its ID, so the folders are the list of worlds.
static func get_world_ids() -> PackedStringArray:
	if not DirAccess.dir_exists_absolute(WORLDS_DIR):
		return []
	return DirAccess.get_directories_at(WORLDS_DIR)

# Worlds made before worlds had names go by their ID.
static func get_world_name(world_id: String) -> String:
	var config := ConfigFile.new()
	config.load(_world_file(world_id, "world.cfg"))
	return config.get_value("world", "name", "World " + world_id)

# Dead worlds count too, so there's no mix-up if they can be revisited someday.
# Names that only differ in upper and lower case are treated as the same.
static func is_world_name_taken(world_name: String) -> bool:
	for world_id in get_world_ids():
		if get_world_name(world_id).to_lower() == world_name.to_lower():
			return true
	return false

# Makes a new world and returns its ID. Check that the name isn't taken first.
static func create_world(world_name: String) -> String:
	var world_id := "%08x" % randi()
	var path := _world_file(world_id, "world.cfg")
	_check(DirAccess.make_dir_recursive_absolute(path.get_base_dir()), path)
	var config := ConfigFile.new()
	config.set_value("world", "version", WORLD_VERSION)
	config.set_value("world", "name", world_name)
	config.set_value("world", "created", Time.get_datetime_string_from_system(true))
	_check(config.save(path), path)
	return world_id

# The creature died here. Everything about the world is kept.
static func mark_world_dead(world_id: String) -> void:
	var path := _world_file(world_id, "world.cfg")
	var config := ConfigFile.new()
	config.load(path)  # Keep the other facts about the world.
	config.set_value("world", "is_dead", true)
	_check(config.save(path), path)

static func is_world_dead(world_id: String) -> bool:
	var config := ConfigFile.new()
	config.load(_world_file(world_id, "world.cfg"))
	return config.get_value("world", "is_dead", false)

static func save_world_state(world_id: String, state: Dictionary) -> void:
	var path := _world_file(world_id, "state.dat")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_check(FileAccess.get_open_error(), path)
		return
	file.store_var(state)
	file.close()

static func save_world_stats(world_id: String, stats: Dictionary) -> void:
	var path := _world_file(world_id, "world.cfg")
	var config := ConfigFile.new()
	config.load(path)  # Keep the other facts about the world.
	for stat in stats:
		config.set_value("stats", stat, stats[stat])
	_check(config.save(path), path)

# Only has the stats that were saved, so a new world's is empty.
static func load_world_stats(world_id: String) -> Dictionary:
	var config := ConfigFile.new()
	config.load(_world_file(world_id, "world.cfg"))
	var stats := {}
	if config.has_section("stats"):
		for stat in config.get_section_keys("stats"):
			stats[stat] = config.get_value("stats", stat)
	return stats

# Returns an empty dictionary if the world should start fresh.
static func load_world_state(world_id: String) -> Dictionary:
	var path := _world_file(world_id, "state.dat")
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not read %s" % path)
		return {}
	var state = file.get_var()
	return state if state is Dictionary else {}

# Forget what happened in a world, stats included, but keep the world itself.
static func reset_world(world_id: String) -> void:
	var state_path := _world_file(world_id, "state.dat")
	if FileAccess.file_exists(state_path):
		_check(DirAccess.remove_absolute(state_path), state_path)

	var path := _world_file(world_id, "world.cfg")
	var config := ConfigFile.new()
	config.load(path)
	if config.has_section("stats"):
		config.erase_section("stats")
		_check(config.save(path), path)

static func _world_file(world_id: String, file_name: String) -> String:
	return WORLDS_DIR.path_join(world_id).path_join(file_name)

static func _check(error: Error, path: String) -> void:
	if error != OK:
		push_error("Could not save %s: %s" % [path, error_string(error)])

extends Node

# Decides which screen is showing: the start screen or the game.

const START_SCREEN_SCENE = preload("res://ui/start_screen.tscn")
const GAME_SCENE = preload("res://game/game.tscn")
const SaveData = preload("res://save_data/save_data.gd")

# Whichever screen is showing right now.
var current_screen

func _ready() -> void:
	show_start_screen()

func show_start_screen() -> void:
	var start_screen = START_SCREEN_SCENE.instantiate()
	start_screen.start_pressed.connect(start_game)
	start_screen.show_high_score(SaveData.load_high_score())
	var world_id = find_living_world()
	if world_id != "":
		start_screen.show_resume(SaveData.load_world_state(world_id).get("score", 0))
	switch_to(start_screen)

func start_game() -> void:
	# The game may have been paused when restart was pressed.
	get_tree().paused = false
	var game = GAME_SCENE.instantiate()
	game.world_id = find_living_world()
	if game.world_id == "":
		game.world_id = SaveData.create_world()
	game.restart_requested.connect(start_game)
	switch_to(game)

# For now there's only ever one living world. A new one is made the first time
# start is pressed, and whenever the last one has died. Returns "" if there's no
# living world.
func find_living_world() -> String:
	for world_id in SaveData.get_world_ids():
		if not SaveData.is_world_dead(world_id):
			return world_id
	return ""

# Throw away the old screen, if there is one, and show the new one.
func switch_to(new_screen) -> void:
	if current_screen:
		current_screen.queue_free()
	current_screen = new_screen
	add_child(current_screen)

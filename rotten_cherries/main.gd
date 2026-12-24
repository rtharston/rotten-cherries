extends Node

# Decides which screen is showing: the game, or one of the menus before it.

const START_SCREEN_SCENE = preload("res://ui/start_screen.tscn")
const CREATE_WORLD_SCREEN_SCENE = preload("res://ui/create_world_screen.tscn")
const CHOOSE_WORLD_SCREEN_SCENE = preload("res://ui/choose_world_screen.tscn")
const GAME_SCENE = preload("res://game/game.tscn")
const SaveData = preload("res://save_data/save_data.gd")
const Items = preload("res://items/items.gd")
const Places = preload("res://items/places.gd")

# Whichever screen is showing right now.
var current_screen

func _ready() -> void:
	var problems = Items.load_items() + Places.load_places()
	if problems.is_empty():
		show_start_screen()
	else:
		show_problems(problems)

# Stop here rather than play with a broken config file, which could change the
# items in saved worlds.
func show_problems(problems: PackedStringArray) -> void:
	for problem in problems:
		push_error(problem)
	var label := Label.new()
	label.text = "Please fix these config files:\n\n" + "\n".join(problems)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)

func show_start_screen() -> void:
	var start_screen = START_SCREEN_SCENE.instantiate()
	var world_to_resume = SaveData.get_world_to_resume()
	if world_to_resume != "":
		start_screen.resume_pressed.connect(start_game.bind(world_to_resume))
		# This copy is only for looking at. Resuming loads the world again.
		var frozen_game = GAME_SCENE.instantiate()
		frozen_game.world_id = world_to_resume
		frozen_game.freeze()
		start_screen.show_world_to_resume(
			SaveData.get_world_name(world_to_resume),
			SaveData.load_world_state(world_to_resume).get("score", 0),
			frozen_game)
	start_screen.choose_world_pressed.connect(show_choose_world_screen)
	start_screen.show_high_score(SaveData.load_high_score())
	switch_to(start_screen)

func show_create_world_screen() -> void:
	var create_world_screen = CREATE_WORLD_SCREEN_SCENE.instantiate()
	create_world_screen.world_named.connect(create_world)
	create_world_screen.back_pressed.connect(show_choose_world_screen)
	switch_to(create_world_screen)

func show_choose_world_screen() -> void:
	var choose_world_screen = CHOOSE_WORLD_SCREEN_SCENE.instantiate()
	choose_world_screen.world_chosen.connect(start_game)
	choose_world_screen.create_world_pressed.connect(show_create_world_screen)
	choose_world_screen.back_pressed.connect(show_start_screen)
	switch_to(choose_world_screen)

func create_world(world_name: String) -> void:
	start_game(SaveData.create_world(world_name))

# Every world gets a new Game, so nothing carries over from the last one.
func start_game(world_id: String) -> void:
	SaveData.save_last_world(world_id)
	var game = GAME_SCENE.instantiate()
	game.world_id = world_id
	game.exit_requested.connect(show_start_screen)
	switch_to(game)

# Throw away the old screen, if there is one, and show the new one.
func switch_to(new_screen) -> void:
	# The game may have been paused when it was left.
	get_tree().paused = false
	if current_screen:
		current_screen.queue_free()
	current_screen = new_screen
	add_child(current_screen)

extends Node

# Decides which screen is showing: the start screen or the game.

const START_SCREEN_SCENE = preload("res://ui/start_screen.tscn")
const GAME_SCENE = preload("res://game/game.tscn")

# Whichever screen is showing right now.
var current_screen

func _ready() -> void:
	show_start_screen()

func show_start_screen() -> void:
	var start_screen = START_SCREEN_SCENE.instantiate()
	start_screen.start_pressed.connect(start_game)
	switch_to(start_screen)

func start_game() -> void:
	# The game may have been paused when restart was pressed.
	get_tree().paused = false
	var game = GAME_SCENE.instantiate()
	game.restart_requested.connect(start_game)
	switch_to(game)

# Throw away the old screen, if there is one, and show the new one.
func switch_to(new_screen) -> void:
	if current_screen:
		current_screen.queue_free()
	current_screen = new_screen
	add_child(current_screen)

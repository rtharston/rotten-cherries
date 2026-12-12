extends Node

# Decides which screen is showing. For now that's always the game;
# a start menu can be added here later.

const GAME_SCENE = preload("res://game/game.tscn")

var game

func _ready() -> void:
	start_game()

# Throw away the old game, if there is one, and start a fresh one.
func start_game() -> void:
	if game:
		game.queue_free()
	game = GAME_SCENE.instantiate()
	game.restart_requested.connect(start_game)
	add_child(game)

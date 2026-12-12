extends Node2D

# A place the creature can visit. The game uses these three things, so
# every new location needs them too: the collected signal,
# get_start_position() and hide_collectibles().

signal collected(points: int, damage: int)

# How many cherries out of 10 are good, on average.
@export var chance_of_good = 7

# Every cherry inside the Cherries node works, however many there are.
@onready var cherries = $Cherries

func _ready() -> void:
	for cherry in cherries.get_children():
		# bind() adds the cherry as the last argument, so we know which one it was.
		cherry.collected.connect(_on_cherry_collected.bind(cherry))
		cherry.shot.connect(place_cherry.bind(cherry))
		place_cherry(cherry)

func get_start_position() -> Vector2:
	return $StartPosition.position

func hide_collectibles() -> void:
	cherries.hide()

# Turn a cherry into a "new" one: good or rotten, somewhere else on screen.
func place_cherry(cherry) -> void:
	cherry.set_is_good(randi_range(1, 10) <= chance_of_good)
	cherry.randomize_position()

func _on_cherry_collected(points: int, damage: int, cherry) -> void:
	collected.emit(points, damage)
	place_cherry(cherry)

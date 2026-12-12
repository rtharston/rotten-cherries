extends Node2D

# A place the creature can visit. The game uses these three things, so
# every new location needs them too: the item_collected signal,
# get_start_position() and hide_collectibles().

signal item_collected(points: int, damage: int)

@export var good_cherries_out_of_10 = 7

# Every cherry inside the Cherries node works, however many there are.
@onready var cherries = $Cherries

func _ready() -> void:
	for cherry in cherries.get_children():
		# bind() adds the cherry as the last argument, so we know which one it was.
		cherry.collected.connect(_on_cherry_collected.bind(cherry))
		cherry.hit_by_fireball.connect(respawn_cherry.bind(cherry))
		respawn_cherry(cherry)

func get_start_position() -> Vector2:
	return $StartPosition.position

func hide_collectibles() -> void:
	cherries.hide()

# Turn a cherry into a "new" one: good or rotten, somewhere else on screen.
func respawn_cherry(cherry) -> void:
	cherry.set_is_good(randi_range(1, 10) <= good_cherries_out_of_10)
	cherry.randomize_position()

func _on_cherry_collected(points: int, damage: int, cherry) -> void:
	item_collected.emit(points, damage)
	respawn_cherry(cherry)

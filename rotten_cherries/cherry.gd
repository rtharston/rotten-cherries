extends Area2D

@export var chance_of_good = 7
var is_good: bool = true

const good_cherry_texture = preload("res://cherry.png")
const rotten_cherry_texture = preload("res://rotten_cherry.png")

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func set_is_good() -> void:
	is_good = randi_range(0, 10) < chance_of_good
	if is_good:
		$Sprite2D.texture = good_cherry_texture
	else:
		$Sprite2D.texture = rotten_cherry_texture

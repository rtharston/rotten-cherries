extends Area2D

var is_good: bool = true

const good_cherry_texture = preload("res://cherry/cherry.png")
const rotten_cherry_texture = preload("res://cherry/rotten_cherry.png")

@onready var screen_size := get_viewport_rect().size

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func set_is_good(new_value: bool) -> void:
	is_good = new_value
	if is_good:
		$Sprite2D.texture = good_cherry_texture
	else:
		$Sprite2D.texture = rotten_cherry_texture

func randomize_position() -> void:
	position = screen_size * Vector2(randf(), randf())

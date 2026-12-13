extends CanvasLayer

signal start_pressed

const Locations = preload("res://locations/locations.gd")

func _ready() -> void:
	# Show one of the locations behind the menu, a different one each time.
	$Background.texture = Locations.random_background()
	$Center/Items/StartButton.pressed.connect(start_pressed.emit)

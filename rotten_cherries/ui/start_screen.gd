extends CanvasLayer

signal create_world_pressed
signal choose_world_pressed

const Locations = preload("res://locations/locations.gd")

func _ready() -> void:
	# Show one of the locations behind the menu, a different one each time.
	$Background.texture = Locations.random_background()
	$Center/Items/WorldButtons/CreateButton.pressed.connect(create_world_pressed.emit)
	$Center/Items/WorldButtons/ChooseButton.pressed.connect(choose_world_pressed.emit)

func show_high_score(high_score: int) -> void:
	$Center/Items/HighScore.text = "High Score: %d" % high_score

# There's nothing to choose from until a world has been created.
func set_choose_enabled(enabled: bool) -> void:
	$Center/Items/WorldButtons/ChooseButton.disabled = not enabled

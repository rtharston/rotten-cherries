extends CanvasLayer

signal resume_pressed
signal choose_world_pressed

const Locations = preload("res://locations/locations.gd")

func _ready() -> void:
	# Show one of the locations behind the menu, a different one each time.
	$Background.texture = Locations.random_background()
	$Center/Items/WorldButtons/ResumeButton.pressed.connect(resume_pressed.emit)
	$Center/Items/WorldButtons/ChooseButton.pressed.connect(choose_world_pressed.emit)

func show_high_score(high_score: int) -> void:
	$Center/Items/HighScore.text = "High Score: %d" % high_score

# There's nothing to resume if the last world is missing or dead.
func set_resume_enabled(enabled: bool) -> void:
	$Center/Items/WorldButtons/ResumeButton.disabled = not enabled

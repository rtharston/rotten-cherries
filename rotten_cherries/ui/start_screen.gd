extends CanvasLayer

signal start_pressed

const Locations = preload("res://locations/locations.gd")

func _ready() -> void:
	# Show one of the locations behind the menu, a different one each time.
	$Background.texture = Locations.random_background()
	$Center/Items/StartRow/StartButton.pressed.connect(start_pressed.emit)

func show_high_score(high_score: int) -> void:
	$Center/Items/HighScore.text = "High Score: %d" % high_score

# Call this when there's a world to go back to, instead of starting a new one.
func show_resume(current_score: int) -> void:
	$Center/Items/StartRow/StartButton.text = "Resume"
	$Center/Items/StartRow/CurrentScore.text = "Score: %d" % current_score
	$Center/Items/StartRow/CurrentScore.show()

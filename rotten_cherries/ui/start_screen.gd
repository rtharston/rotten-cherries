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

# The resume button is disabled unless this is called, because there's nothing to
# resume if the last world is missing or dead.
func show_world_to_resume(world_name: String, score: int) -> void:
	var button = $Center/Items/WorldButtons/ResumeButton
	button.disabled = false
	# The theme only greys out a button's own text, so its labels start faded.
	button.get_node("Lines").modulate.a = 1.0
	button.get_node("Lines/World").show()
	button.get_node("Lines/World/Name").text = world_name
	button.get_node("Lines/World/Score").text = "Score: %d" % score

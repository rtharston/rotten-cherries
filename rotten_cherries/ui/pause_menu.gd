extends CanvasLayer

# Process Mode is set to "When Paused" in pause_menu.tscn, so these buttons
# work while the rest of the game is frozen.

signal resume_pressed
signal restart_pressed

func _ready() -> void:
	$Center/Items/ResumeButton.pressed.connect(resume_pressed.emit)
	$Center/Items/RestartButton.pressed.connect(restart_pressed.emit)

extends CanvasLayer

# Process Mode is set to "When Paused" in pause_menu.tscn, so these buttons
# work while the rest of the game is frozen.

signal resume_pressed
signal exit_pressed

func _ready() -> void:
	$Center/Items/ResumeButton.pressed.connect(resume_pressed.emit)
	$Center/Items/ExitButton.pressed.connect(exit_pressed.emit)

func show_world_name(world_name: String) -> void:
	$Center/Items/WorldName.text = world_name

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		# Mark the key press as used, so the game doesn't see it too and
		# pause again straight away.
		get_viewport().set_input_as_handled()
		resume_pressed.emit()

extends CanvasLayer

signal start_pressed

func _ready() -> void:
	$Center/Items/StartButton.pressed.connect(start_pressed.emit)

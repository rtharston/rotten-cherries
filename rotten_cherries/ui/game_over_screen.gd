extends CanvasLayer

signal restart_pressed

func _ready() -> void:
	$Center/Items/RestartButton.pressed.connect(restart_pressed.emit)

func show_score(final_score: int) -> void:
	$Center/Items/FinalScore.text = "Score: %d" % final_score

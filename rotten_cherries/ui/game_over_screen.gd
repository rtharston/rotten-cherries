extends CanvasLayer

signal exit_pressed

func _ready() -> void:
	$Center/Items/ExitButton.pressed.connect(exit_pressed.emit)

func show_score(final_score: int, high_score: int) -> void:
	$Center/Items/FinalScore.text = "Score: %d" % final_score
	$Center/Items/HighScore.text = "High Score: %d" % high_score

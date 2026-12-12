extends CanvasLayer

@onready var score_label = $Score
@onready var health_label = $Health
@onready var restart_button = $RestartButton

func set_score(new_score: int) -> void:
	score_label.text = "Score: %d" % new_score

func set_health(new_health: int) -> void:
	health_label.text = "Health: %d" % new_health

func show_restart_button() -> void:
	restart_button.show()

func hide_restart_button() -> void:
	restart_button.hide()

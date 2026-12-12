extends Area2D

const SPEED = 700.0
const OFF_SCREEN_MARGIN = 100.0

var direction: Vector2 = Vector2.ZERO

func _ready() -> void:
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	position += direction * SPEED * delta
	if not get_viewport_rect().grow(OFF_SCREEN_MARGIN).has_point(position):
		queue_free()

func _on_area_entered(_area: Area2D) -> void:
	queue_free()

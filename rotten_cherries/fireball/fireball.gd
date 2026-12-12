extends Area2D

const SPEED = 700.0

var direction: Vector2 = Vector2.ZERO

func _physics_process(delta: float) -> void:
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	#var direction := Input.get_vector("left", "right", "up", "down")
	position += direction * SPEED * delta


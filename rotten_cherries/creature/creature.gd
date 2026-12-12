extends CharacterBody2D

signal health_changed(new_health: int)
signal died
signal fire_requested(from_position: Vector2, direction: Vector2)

const SPEED = 300.0
const MAX_HEALTH = 10

@onready var screen_size := get_viewport_rect().size

var health: int = MAX_HEALTH
var facing_direction: Vector2 = Vector2.RIGHT

func _physics_process(_delta: float) -> void:
	if health == 0:
		return

	var direction := Input.get_vector("left", "right", "up", "down")
	velocity = direction * SPEED

	move_and_slide()
	position = position.clamp(Vector2.ZERO, screen_size)

	if direction != Vector2.ZERO:
		facing_direction = direction.normalized()

	if Input.is_action_just_pressed("fire"):
		fire_requested.emit(position, facing_direction)

func take_damage(amount: int) -> void:
	if amount <= 0 or health == 0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health)
	if health == 0:
		hide()
		# Deferred because Godot can't change collisions in the middle of one.
		$CollisionShape2D.set_deferred("disabled", true)
		died.emit()

# Bring the creature back with full health.
func reset(start_position: Vector2) -> void:
	position = start_position
	health = MAX_HEALTH
	health_changed.emit(health)
	show()
	$CollisionShape2D.set_deferred("disabled", false)

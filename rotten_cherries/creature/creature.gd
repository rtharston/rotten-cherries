extends CharacterBody2D

signal health_changed(new_health: int)
signal died
signal fire_requested(from_position: Vector2, direction: Vector2)

const SPEED = 300.0
const MAX_HEALTH = 10

@onready var screen_size := get_viewport_rect().size

var health: int = MAX_HEALTH
# How many fireballs can be flying at once. Upgrades can raise this.
var max_fireballs: int = 1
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
		_update_sprite_facing()

	if Input.is_action_just_pressed("fire"):
		fire_requested.emit(position, facing_direction)

# The texture faces right. Rotate it toward the facing direction, and mirror it
# when facing left so the creature doesn't end up upside down.
func _update_sprite_facing() -> void:
	var sprite: Sprite2D = $Sprite2D
	if facing_direction.x < 0:
		sprite.flip_v = true
	elif facing_direction.x > 0:
		sprite.flip_v = false
	sprite.rotation = facing_direction.angle()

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

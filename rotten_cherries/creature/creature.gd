extends CharacterBody2D

signal health_changed(new_health: int)
signal died
signal moved(distance: float)
signal fire_requested(from_position: Vector2, direction: Vector2)

const SPEED = 300.0
const MAX_HEALTH = 10
# In the texture the creature faces right, but its mouth is about 60 degrees
# below that, toward the lower right (clockwise, since y points down).
const MOUTH_ANGLE = PI / 3.0
# How far from the creature's center fireballs start, so they appear to come
# out of its mouth rather than its middle.
const FIRE_OFFSET = 30.0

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

	var old_position := position
	move_and_slide()
	position = position.clamp(Vector2.ZERO, screen_size)
	# Measured afterwards, so pushing against the edge of the screen doesn't count.
	if position != old_position:
		moved.emit(old_position.distance_to(position))

	if direction != Vector2.ZERO:
		facing_direction = direction.normalized()
		_update_sprite_facing()

	if Input.is_action_just_pressed("fire"):
		fire_requested.emit(position + facing_direction * FIRE_OFFSET, facing_direction)

# Rotate the sprite so its mouth points along the facing direction, and mirror
# it when facing left so the creature doesn't end up upside down.
func _update_sprite_facing() -> void:
	var sprite: Sprite2D = $Sprite2D
	if facing_direction.x < 0:
		sprite.flip_v = true
	elif facing_direction.x > 0:
		sprite.flip_v = false
	# Mirroring flips which side of the texture's axis the mouth is on.
	var mouth_angle := -MOUTH_ANGLE if sprite.flip_v else MOUTH_ANGLE
	sprite.rotation = facing_direction.angle() - mouth_angle

# Get some health back, up to the most there can be.
func heal(amount: int) -> void:
	if amount <= 0 or health == 0:
		return
	health = mini(health + amount, MAX_HEALTH)
	health_changed.emit(health)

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

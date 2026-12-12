extends CharacterBody2D

const SPEED = 300.0
@onready var screen_size := get_viewport_rect().size

@onready var game_scene = $".."
@onready var fireball = $"../Fireball"

var facing_direction: Vector2 = Vector2.RIGHT

func _physics_process(delta: float) -> void:
	if game_scene.health <= 0:
		return
	
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_vector("left", "right", "up", "down")
	velocity = direction * SPEED

	move_and_slide()
	position = position.clamp(Vector2.ZERO, screen_size)
	
	if direction != Vector2.ZERO:
		facing_direction = direction.normalized()
	
	if Input.is_action_just_pressed("fire"):
		fire()

func fire() -> void:
	fireball.direction = facing_direction
	fireball.position = position

extends CharacterBody2D


const SPEED = 300.0
@onready var cherry = $"../Cherry"
@onready var screen_size := get_viewport_rect().size


func _physics_process(delta: float) -> void:
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_vector("left", "right", "up", "down")
	velocity = direction * SPEED

	move_and_slide()
	position = position.clamp(Vector2.ZERO, screen_size)

func _on_cherry_body_entered(body: Node2D) -> void:	
	# set up the new cherry
	# pick the type
	# TODO: put this somewhere else
	cherry.set_is_good()
	
	# position
	cherry.position = Vector2(randi_range(10,1000), randi_range(10,600))

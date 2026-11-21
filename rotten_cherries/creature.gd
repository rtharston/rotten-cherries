extends CharacterBody2D


const SPEED = 300.0
@onready var cherry = $"../Cherry"
@onready var score_label = $"../Score"
@onready var health_label = $"../Health"
@onready var screen_size := get_viewport_rect().size

var health = 5
var score = 0

func set_score_label() -> void:
	score_label.text = "Score: %d" % score
	
func set_health_label() -> void:
	health_label.text = "Health: %d" % health
	

func _ready() -> void:
	set_score_label()
	set_health_label()

func _physics_process(delta: float) -> void:
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_vector("left", "right", "up", "down")
	velocity = direction * SPEED

	move_and_slide()
	position = position.clamp(Vector2.ZERO, screen_size)

func _on_cherry_body_entered(body: Node2D) -> void:	
	if cherry.is_good:
		score += 1
		set_score_label()
	else:
		health -= 1
		set_health_label()
		if health == 0:
			queue_free()
			# TODO: add an end screen and way to start over
	
	# set up the new cherry
	cherry.set_is_good()
	
	cherry.position = screen_size * Vector2(randf(), randf())

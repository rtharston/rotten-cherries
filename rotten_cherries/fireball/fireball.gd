extends Area2D

const SPEED = 700.0

@onready var game_scene = $".."
var direction: Vector2 = Vector2.ZERO
var fired: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	#var direction := Input.get_vector("left", "right", "up", "down")
	position += direction * SPEED * delta


func _on_cherry_area_entered(body: Node2D) -> void:	
	game_scene.shot_cherry()
	position = game_scene.OFF_SCENE_POSITION
	direction = Vector2.ZERO

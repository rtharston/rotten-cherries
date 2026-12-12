extends CanvasLayer

@onready var score_label = $"Score"
@onready var health_label = $"Health"

@onready var restart_button = $"RestartButton"

@onready var creature = $"Creature"
@onready var cherry = $"Cherry"
@onready var fireball = $"Fireball"

@export var chance_of_good = 7

signal health_changed(new_health)
signal score_changed(new_score)

const CREATURE_START_POSITION = Vector2(200, 200)
const OFF_SCENE_POSITION = Vector2(-100, -100)

const DEFAULT_HEALTH = 10

var health = DEFAULT_HEALTH:
	set(value):
		if value < 0:
			assert("don't go less than 0")
			return
		if health == value:
			return
		health = value
		health_changed.emit(health)
		update_health_label(health)
		if health == 0:
			creature.position = OFF_SCENE_POSITION
			restart_button.visible = true
			#cherry.position = OFF_SCENE_POSITION * 10
			#creature.queue_free()
			# TODO: add an end screen and way to start over

var score = 0:
	set(value):
		if score == value:
			return
		score = value
		score_changed.emit(score)
		update_score_label(score)

func update_score_label(new_value: int) -> void:
	score_label.text = "Score: %d" % new_value
	
func update_health_label(new_value: int) -> void:
	health_label.text = "Health: %d" % new_value
	
func _ready() -> void:
	# Cherry, Creature and Fireball are separate scenes, so connect them here.
	cherry.body_entered.connect(creature._on_cherry_body_entered)
	cherry.area_entered.connect(fireball._on_cherry_area_entered)

	restart()
	update_score_label(score)
	update_health_label(health)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if health <= 0 and Input.is_action_just_pressed("restart"):
		restart()

func hit_cherry() -> void:
	if cherry.is_good:
		score += 1
	else:
		health -= 1

	recreate_cherry()

func shot_cherry() -> void:
	recreate_cherry()

func recreate_cherry() -> void:
	if health == 0:
		cherry.position = OFF_SCENE_POSITION * 10
	else:
		# set up the new cherry
		var new_is_good = randi_range(0, 10) < chance_of_good
		cherry.set_is_good(new_is_good)
		cherry.randomize_position()

func restart() -> void:
	restart_button.visible = false
	health = DEFAULT_HEALTH
	score = 0
	creature.position = CREATURE_START_POSITION
	recreate_cherry()
	

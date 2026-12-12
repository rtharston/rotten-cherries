extends CanvasLayer

const FIREBALL_SCENE = preload("res://fireball/fireball.tscn")
const CREATURE_START_POSITION = Vector2(200, 200)

signal score_changed(new_score: int)

@export var chance_of_good = 7

@onready var creature = $"Creature"
@onready var fireballs = $"Fireballs"
@onready var hud = $"HUD"

# Every cherry in the scene. cherry.tscn puts itself in the "cherries" group.
@onready var cherries = get_tree().get_nodes_in_group("cherries")

var score = 0:
	set(value):
		score = value
		score_changed.emit(score)

func _ready() -> void:
	score_changed.connect(hud.set_score)
	creature.health_changed.connect(hud.set_health)
	creature.died.connect(_on_creature_died)
	creature.fire_requested.connect(_on_creature_fire_requested)

	for cherry in cherries:
		# bind() adds the cherry as the last argument, so we know which one it was.
		cherry.collected.connect(_on_cherry_collected.bind(cherry))
		cherry.shot.connect(place_cherry.bind(cherry))

	restart()

func _process(_delta: float) -> void:
	if creature.health == 0 and Input.is_action_just_pressed("restart"):
		restart()

func restart() -> void:
	hud.hide_restart_button()
	score = 0
	creature.reset(CREATURE_START_POSITION)
	for cherry in cherries:
		cherry.show()
		place_cherry(cherry)

# Turn a cherry into a "new" one: good or rotten, somewhere else on screen.
func place_cherry(cherry) -> void:
	cherry.set_is_good(randi_range(0, 10) < chance_of_good)
	cherry.randomize_position()

func clear_fireballs() -> void:
	for fireball in fireballs.get_children():
		fireball.queue_free()

func _on_cherry_collected(points: int, damage: int, cherry) -> void:
	if creature.health == 0:
		return
	score += points
	creature.take_damage(damage)
	place_cherry(cherry)

func _on_creature_fire_requested(from_position: Vector2, direction: Vector2) -> void:
	# Only one fireball at a time: a new shot replaces the old one.
	clear_fireballs()
	var fireball = FIREBALL_SCENE.instantiate()
	fireball.position = from_position
	fireball.direction = direction
	fireballs.add_child(fireball)

func _on_creature_died() -> void:
	# TODO: add an end screen
	hud.show_restart_button()
	clear_fireballs()
	for cherry in cherries:
		cherry.hide()

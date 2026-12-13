extends CanvasLayer

# A scrolling list of the worlds, with a button for each. Dead worlds are greyed
# out at the bottom, and can be hidden with the check box.

signal world_chosen(world_id: String)
signal create_world_pressed
signal back_pressed

const WORLD_BUTTON_SCENE = preload("res://ui/world_button.tscn")
const SaveData = preload("res://save_data/save_data.gd")

@onready var worlds = $Margin/Items/Scroll/Worlds
@onready var show_dead = $Margin/Items/BottomRow/ShowDead

var dead_world_buttons = []

func _ready() -> void:
	$Margin/Items/BottomRow/BackButton.pressed.connect(back_pressed.emit)
	$Margin/Items/BottomRow/CreateButton.pressed.connect(create_world_pressed.emit)
	show_dead.toggled.connect(_on_show_dead_toggled)

	var world_ids = Array(SaveData.get_world_ids())
	world_ids.sort_custom(_comes_before)
	for world_id in world_ids:
		add_world_button(world_id)
	_on_show_dead_toggled(show_dead.button_pressed)

# Living worlds come first, and each group is sorted by name.
func _comes_before(a: String, b: String) -> bool:
	var a_is_dead = SaveData.is_world_dead(a)
	if a_is_dead != SaveData.is_world_dead(b):
		return not a_is_dead
	return SaveData.get_world_name(a).naturalnocasecmp_to(SaveData.get_world_name(b)) < 0

func add_world_button(world_id: String) -> void:
	var button = WORLD_BUTTON_SCENE.instantiate()
	var score = SaveData.load_world_state(world_id).get("score", 0)
	button.get_node("Margin/Row/Name").text = SaveData.get_world_name(world_id)
	button.get_node("Margin/Row/Score").text = "Score: %d" % score
	button.pressed.connect(world_chosen.emit.bind(world_id))
	if SaveData.is_world_dead(world_id):
		button.disabled = true
		# The theme only greys out a button's own text, not labels inside it.
		button.get_node("Margin").modulate.a = 0.4
		dead_world_buttons.append(button)
	worlds.add_child(button)

func _on_show_dead_toggled(should_show: bool) -> void:
	for button in dead_world_buttons:
		button.visible = should_show

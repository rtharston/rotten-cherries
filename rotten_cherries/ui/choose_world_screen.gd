extends CanvasLayer

# A scrolling list of the living worlds, with a button for each.

signal world_chosen(world_id: String)
signal back_pressed

const WORLD_BUTTON_SCENE = preload("res://ui/world_button.tscn")
const SaveData = preload("res://save_data/save_data.gd")

@onready var worlds = $Margin/Items/Scroll/Worlds

func _ready() -> void:
	$Margin/Items/BackButton.pressed.connect(back_pressed.emit)

	var world_ids = SaveData.get_living_world_ids()
	world_ids.sort_custom(func(a, b):
		return SaveData.get_world_name(a).naturalnocasecmp_to(SaveData.get_world_name(b)) < 0)
	for world_id in world_ids:
		add_world_button(world_id)

func add_world_button(world_id: String) -> void:
	var button = WORLD_BUTTON_SCENE.instantiate()
	var score = SaveData.load_world_state(world_id).get("score", 0)
	button.get_node("Margin/Row/Name").text = SaveData.get_world_name(world_id)
	button.get_node("Margin/Row/Score").text = "Score: %d" % score
	button.pressed.connect(world_chosen.emit.bind(world_id))
	worlds.add_child(button)

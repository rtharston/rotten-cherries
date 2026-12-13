extends CanvasLayer

# Asks for the new world's name. Everything is near the top of the screen so a
# phone's keyboard doesn't cover it.

signal world_named(world_name: String)
signal back_pressed

const SaveData = preload("res://save_data/save_data.gd")

@onready var name_edit = $Items/Row/NameEdit
@onready var create_button = $Items/Row/CreateButton
@onready var message = $Items/Message

func _ready() -> void:
	$Items/Row/BackButton.pressed.connect(back_pressed.emit)
	create_button.pressed.connect(_confirm)
	name_edit.text_changed.connect(_on_name_changed)
	# Pressing Enter does the same as the create button.
	name_edit.text_submitted.connect(func(_text): _confirm())
	_on_name_changed("")
	# Start typing straight away. This also opens the keyboard on a phone.
	name_edit.edit()

func get_world_name() -> String:
	return name_edit.text.strip_edges()

func _on_name_changed(_text: String) -> void:
	var world_name = get_world_name()
	var is_taken = SaveData.is_world_name_taken(world_name)
	message.text = "That name has already been used" if is_taken else ""
	create_button.disabled = world_name == "" or is_taken

func _confirm() -> void:
	if not create_button.disabled:
		name_edit.unedit()  # Closes the keyboard on a phone.
		world_named.emit(get_world_name())

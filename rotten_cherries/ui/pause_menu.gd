extends CanvasLayer

# Process Mode is set to "When Paused" in pause_menu.tscn, so these buttons
# work while the rest of the game is frozen.

signal resume_pressed
signal exit_pressed

func _ready() -> void:
	$Center/Columns/Items/ResumeButton.pressed.connect(resume_pressed.emit)
	$Center/Columns/Items/ExitButton.pressed.connect(exit_pressed.emit)

# Takes the stacks from Inventory.get_stacks().
func show_inventory(stacks: Array) -> void:
	var list = $Center/Columns/Inventory/Scroll/List
	for row in list.get_children():
		list.remove_child(row)
		row.queue_free()
	if stacks.is_empty():
		list.add_child(_make_label("Nothing yet"))
	for stack in stacks:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var icon := TextureRect.new()
		icon.texture = stack.item.get_texture()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(44, 44)
		row.add_child(icon)
		row.add_child(_make_label("%s × %d" % [stack.item.get_display_name(), stack.count]))
		list.add_child(row)

func _make_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 32)
	return label

func show_world_name(world_name: String) -> void:
	$Center/Columns/Items/WorldName.text = world_name

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		# Mark the key press as used, so the game doesn't see it too and
		# pause again straight away.
		get_viewport().set_input_as_handled()
		resume_pressed.emit()

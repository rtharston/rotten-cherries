extends CanvasLayer

# Process Mode is set to "When Paused" in pause_menu.tscn, so these buttons
# work while the rest of the game is frozen.

signal resume_pressed
signal exit_pressed
# An item's action button, like Eat. The key is which kind, like "CHERRY".
signal action_pressed(action: String, key: String)
# The Drop button, which every item has.
signal drop_pressed(key: String)

@onready var list = $Center/Columns/Inventory/Scroll/List
@onready var actions = $Center/Columns/Inventory/Actions

# Which row is selected, or "" for none.
var selected_key := ""

func _ready() -> void:
	$Center/Columns/Items/ResumeButton.pressed.connect(resume_pressed.emit)
	$Center/Columns/Items/ExitButton.pressed.connect(exit_pressed.emit)

# Takes the stacks from Inventory.get_stacks().
func show_inventory(stacks: Array) -> void:
	_remove_children(list)
	if stacks.is_empty():
		var label := Label.new()
		label.text = "Nothing yet"
		label.add_theme_font_size_override("font_size", 32)
		list.add_child(label)
	var group := ButtonGroup.new()
	var selected_item = null
	for stack in stacks:
		var key: String = stack.item.get_key()
		var row := Button.new()
		row.theme_type_variation = "InventoryRow"
		_fill_row(row, stack.item.get_texture(), "%s × %d" % [stack.item.get_display_name(), stack.count])
		row.custom_minimum_size = Vector2(0, 52)
		# Lets a finger drag on a row scroll the list.
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.toggle_mode = true
		row.button_group = group
		if key == selected_key:
			row.button_pressed = true
			selected_item = stack.item
		row.pressed.connect(_select.bind(stack.item))
		list.add_child(row)
	if selected_item == null:
		selected_key = ""
	_show_actions(selected_item)

# The pictures are different shapes, so each gets the same size square, which
# keeps the names lined up.
func _fill_row(row: Button, texture: Texture2D, text: String) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	# Clicks and drags go to the row.
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 8
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(44, 44)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(icon)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 32)
	line.add_child(label)
	row.add_child(line)

func clear_selection() -> void:
	selected_key = ""

func _select(item) -> void:
	selected_key = item.get_key()
	_show_actions(item)

# A button to drop the selected item, then one for each thing that can be done
# with it.
func _show_actions(item) -> void:
	_remove_children(actions)
	if item == null:
		return
	_add_button("Drop", drop_pressed.emit.bind(selected_key))
	for action in item.get_actions():
		_add_button(item.get_action(action).title, action_pressed.emit.bind(action, selected_key))

func _add_button(text: String, when_pressed: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(170, 80)
	button.pressed.connect(when_pressed)
	actions.add_child(button)

func _remove_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func show_world_name(world_name: String) -> void:
	$WorldName.text = world_name

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		# Mark the key press as used, so the game doesn't see it too and
		# pause again straight away.
		get_viewport().set_input_as_handled()
		resume_pressed.emit()

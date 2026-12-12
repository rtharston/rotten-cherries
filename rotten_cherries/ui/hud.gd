extends CanvasLayer

signal pause_pressed

@onready var score_label = $Score
@onready var health_label = $Health
@onready var pause_button = $PauseButton
@onready var touch_controls = $TouchControls
@onready var fire_button = $TouchControls/BottomRight/FireButton
@onready var joystick = $TouchControls/VirtualJoystick

var joystick_in_use: bool = false

func _ready() -> void:
	# The joystick and fire button are only useful on a touchscreen.
	touch_controls.visible = DisplayServer.is_touchscreen_available()

	joystick.pressed.connect(_on_joystick_pressed)
	joystick.released.connect(_on_joystick_released)
	pause_button.pressed.connect(pause_pressed.emit)

# If the HUD goes away while a finger is on the joystick, let go of its
# direction. Otherwise the next game would think it's still being held.
func _exit_tree() -> void:
	if joystick_in_use:
		for action in ["left", "right", "up", "down"]:
			Input.action_release(action)

func set_score(new_score: int) -> void:
	score_label.text = "Score: %d" % new_score

func set_health(new_health: int) -> void:
	health_label.text = "Health: %d" % new_health

# This only changes how the button looks. The game decides whether a shot is
# allowed, so the keyboard follows the same rule.
func set_fire_button_enabled(enabled: bool) -> void:
	fire_button.modulate.a = 1.0 if enabled else 0.3

func _on_joystick_pressed() -> void:
	joystick_in_use = true

func _on_joystick_released(_input_vector: Vector2) -> void:
	joystick_in_use = false

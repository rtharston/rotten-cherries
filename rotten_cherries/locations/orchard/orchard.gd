extends Node2D

# A place the creature can visit. The game uses these things, so every new
# location needs them too: the item_collected and item_hit signals,
# get_start_position(), hide_pickups(), get_pickups_state(), restore_pickups()
# and drop_item().

signal item_collected(item: Item, points: int, damage: int)
# An item was hit by a fireball.
signal item_hit(item_id: String)

const Items = preload("res://items/items.gd")
const Item = preload("res://items/item.gd")
const PICKUP_SCENE = preload("res://pickups/pickup.tscn")

# How far from the creature's center a dropped item lands: far enough that it
# isn't picked straight back up, and then further if that spot is taken.
const DROP_DISTANCES = [90.0, 140.0]
# Which ways to try, in degrees from the way the creature is facing.
const DROP_ANGLES = [0, 45, -45, 90, -90, 135, -135, 180]
# How close to the edge of the screen, and to other pickups, it can land.
const DROP_MARGIN = 30.0

# Every pickup inside the Pickups node works, however many there are. The ones
# there to begin with are replaced when they're gone. Dropped ones are added.
@onready var pickups = $Pickups

func _ready() -> void:
	for pickup in pickups.get_children():
		_connect_pickup(pickup)
		respawn_pickup(pickup)

func _connect_pickup(pickup) -> void:
	# bind() adds the pickup as the last argument, so we know which one it was.
	pickup.collected.connect(_on_pickup_collected.bind(pickup))
	pickup.hit_by_fireball.connect(_on_pickup_hit_by_fireball.bind(pickup))

# The position is set first, so it never touches anything from somewhere else.
func _add_pickup(at: Vector2):
	var pickup = PICKUP_SCENE.instantiate()
	pickup.position = at
	_connect_pickup(pickup)
	pickups.add_child(pickup)
	return pickup

# Put an item down in front of the creature, or beside or behind it if that
# would be off screen.
func drop_item(item: Item, from: Vector2, facing: Vector2) -> void:
	var pickup = _add_pickup(_find_drop_position(from, facing))
	var state := item.to_save()
	state.position = pickup.position
	state.was_dropped = true
	pickup.restore_state(state)

func _find_drop_position(from: Vector2, facing: Vector2) -> Vector2:
	var screen := get_viewport_rect().grow(-DROP_MARGIN)
	var on_screen := []
	for distance in DROP_DISTANCES:
		for angle in DROP_ANGLES:
			var at: Vector2 = from + facing.rotated(deg_to_rad(angle)) * distance
			if not screen.has_point(at):
				continue
			if pickups.get_children().all(func(other): return other.position.distance_to(at) >= DROP_MARGIN * 2):
				return at
			on_screen.append(at)
	# Everywhere is taken, so share a spot.
	return on_screen[0] if not on_screen.is_empty() else from.clamp(screen.position, screen.end)

func get_start_position() -> Vector2:
	return $StartPosition.position

func hide_pickups() -> void:
	pickups.hide()

# What to save about the pickups. The ones that get replaced come first, in the
# same order as the nodes, and then any dropped ones.
func get_pickups_state() -> Array:
	var states = []
	for pickup in pickups.get_children():
		if not pickup.is_queued_for_deletion():
			states.append(pickup.get_state())
	return states

# If there are more pickups than were saved, the extras stay random.
func restore_pickups(states: Array) -> void:
	var replaced := states.filter(func(state): return not state.get("was_dropped", false))
	for i in mini(replaced.size(), pickups.get_child_count()):
		pickups.get_child(i).restore_state(replaced[i])
	for state in states:
		if state.get("was_dropped", false):
			_add_pickup(state.position).restore_state(state)

# Turn a pickup into a "new" one: a random item, somewhere else on screen.
func respawn_pickup(pickup) -> void:
	# For now every location uses the same odds, from the weights in
	# items.cfg. A location can pick its own items here later.
	pickup.set_new_item(Items.random_id())
	pickup.randomize_position()

# This pickup has been collected or destroyed.
func _use_up(pickup) -> void:
	if pickup.was_dropped:
		pickup.queue_free()  # It stays until the end of the frame.
	else:
		respawn_pickup(pickup)

func _on_pickup_collected(points: int, damage: int, pickup) -> void:
	# The creature and a fireball can reach a dropped one at the same moment.
	if pickup.is_queued_for_deletion():
		return
	# Respawning gives the pickup a new item, so keep hold of this one.
	var item = pickup.item
	# Use it up first. If this kills the creature the world is saved right away,
	# and the item that was just collected shouldn't be in the save.
	_use_up(pickup)
	item_collected.emit(item, points, damage)

func _on_pickup_hit_by_fireball(pickup) -> void:
	if pickup.is_queued_for_deletion():
		return
	var item_id = pickup.item.get_key()
	_use_up(pickup)
	item_hit.emit(item_id)

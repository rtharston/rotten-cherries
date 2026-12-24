extends Node2D

# A place the creature can visit. The game uses these things, so every new
# location needs them too: the item_collected and item_hit signals,
# get_start_position(), hide_pickups(), get_pickups_state() and
# restore_pickups().

signal item_collected(item: Item, points: int, damage: int)
# An item was hit by a fireball.
signal item_hit(item_id: String)

const Items = preload("res://items/items.gd")
const Item = preload("res://items/item.gd")

# Every pickup inside the Pickups node works, however many there are.
@onready var pickups = $Pickups

func _ready() -> void:
	for pickup in pickups.get_children():
		# bind() adds the pickup as the last argument, so we know which one it was.
		pickup.collected.connect(_on_pickup_collected.bind(pickup))
		pickup.hit_by_fireball.connect(_on_pickup_hit_by_fireball.bind(pickup))
		respawn_pickup(pickup)

func get_start_position() -> Vector2:
	return $StartPosition.position

func hide_pickups() -> void:
	pickups.hide()

# What to save about the pickups, in the same order as the nodes.
func get_pickups_state() -> Array:
	var states = []
	for pickup in pickups.get_children():
		states.append(pickup.get_state())
	return states

# If there are more pickups than were saved, the extras stay random.
func restore_pickups(states: Array) -> void:
	for i in mini(states.size(), pickups.get_child_count()):
		pickups.get_child(i).restore_state(states[i])

# Turn a pickup into a "new" one: a random item, somewhere else on screen.
func respawn_pickup(pickup) -> void:
	# For now every location uses the same odds, from the weights in
	# items.cfg. A location can pick its own items here later.
	pickup.set_new_item(Items.random_id())
	pickup.randomize_position()

func _on_pickup_collected(points: int, damage: int, pickup) -> void:
	# Respawning gives the pickup a new item, so keep hold of this one.
	var item = pickup.item
	# Respawn first. If this kills the creature the world is saved right away,
	# and the item that was just collected shouldn't be in the save.
	respawn_pickup(pickup)
	item_collected.emit(item, points, damage)

func _on_pickup_hit_by_fireball(pickup) -> void:
	var item_id = pickup.item.get_key()
	respawn_pickup(pickup)
	item_hit.emit(item_id)

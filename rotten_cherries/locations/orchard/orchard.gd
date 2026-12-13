extends Node2D

# A place the creature can visit. The game uses these things, so every new
# location needs them too: the item_collected and item_hit signals,
# get_start_position(), hide_collectibles(), get_collectibles_state() and
# restore_collectibles().

signal item_collected(item_name: String, points: int, damage: int)
# An item was hit by a fireball.
signal item_hit(item_name: String)

const Collectible = preload("res://collectibles/collectible.gd")

# Every collectible inside the Collectibles node works, however many there are.
@onready var collectibles = $Collectibles

func _ready() -> void:
	for collectible in collectibles.get_children():
		# bind() adds the collectible as the last argument, so we know which one it was.
		collectible.collected.connect(_on_collectible_collected.bind(collectible))
		collectible.hit_by_fireball.connect(_on_collectible_hit_by_fireball.bind(collectible))
		respawn_collectible(collectible)

func get_start_position() -> Vector2:
	return $StartPosition.position

func hide_collectibles() -> void:
	collectibles.hide()

# What to save about the collectibles, in the same order as the nodes.
func get_collectibles_state() -> Array:
	var states = []
	for collectible in collectibles.get_children():
		states.append(collectible.get_state())
	return states

# If there are more collectibles than were saved, the extras stay random.
func restore_collectibles(states: Array) -> void:
	for i in mini(states.size(), collectibles.get_child_count()):
		collectibles.get_child(i).restore_state(states[i])

# Turn a collectible into a "new" one: a random type, somewhere else on screen.
func respawn_collectible(collectible) -> void:
	# For now every location uses the same odds, from the weights in
	# collectible.gd. A location can pick its own types here later.
	collectible.set_type(Collectible.random_type())
	collectible.randomize_position()

func _on_collectible_collected(points: int, damage: int, collectible) -> void:
	# Respawning can change the type, so get the name before that.
	var item_name = collectible.get_item_name()
	# Respawn first. If this kills the creature the world is saved right away,
	# and the item that was just collected shouldn't be in the save.
	respawn_collectible(collectible)
	item_collected.emit(item_name, points, damage)

func _on_collectible_hit_by_fireball(collectible) -> void:
	var item_name = collectible.get_item_name()
	respawn_collectible(collectible)
	item_hit.emit(item_name)

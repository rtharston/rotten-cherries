extends Object

# Things that are about all locations rather than one of them.

# Every location's background. Add a location's background here when the
# location is added, so menus like the start screen can show it.
const BACKGROUNDS: Array[Texture2D] = [
	preload("res://locations/orchard/orchard_v0.png"),
]

static func random_background() -> Texture2D:
	return BACKGROUNDS.pick_random()

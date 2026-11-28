extends Control
## Placeholder start screen until the first playable slice exists.


func _ready() -> void:
	print("pocket-rpg ready, viewport %s" % get_viewport_rect().size)

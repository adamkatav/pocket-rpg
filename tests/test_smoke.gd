extends RefCounted
## Example test: the main scene loads.

var runner


func test_main_scene_loads() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	runner.check(scene != null, "main scene did not load")
	var node := scene.instantiate()
	runner.check(node.has_node("Title"), "main scene has no Title")
	node.free()

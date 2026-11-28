extends RefCounted
## Example test: the main scene loads.

var runner


func test_main_scene_loads() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	runner.check(scene != null, "main scene did not load")
	var node := scene.instantiate()
	runner.check(node.get_script() != null, "main scene has its script")
	node.free()


func test_all_scripts_compile() -> void:
	for dir_path in ["res://scripts", "res://scripts/ui", "res://scripts/core"]:
		var dir := DirAccess.open(dir_path)
		for file in dir.get_files():
			if file.ends_with(".gd"):
				var script: GDScript = load(dir_path + "/" + file)
				runner.check(
					script != null and script.can_instantiate(),
					"%s/%s does not compile" % [dir_path, file]
				)

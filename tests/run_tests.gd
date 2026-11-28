extends SceneTree
## Minimal headless test runner: runs every test_*() method in res://tests/test_*.gd.
## godot --headless --path . -s tests/run_tests.gd   (exit code 1 when a test fails)

var failures := 0


func _init() -> void:
	var dir := DirAccess.open("res://tests")
	var total := 0
	for file in dir.get_files():
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var suite: Object = load("res://tests/" + file).new()
		for m in suite.get_method_list():
			if not String(m.name).begins_with("test_"):
				continue
			total += 1
			var before := failures
			suite.set("runner", self)
			suite.call(m.name)
			print("%s %s.%s" % ["PASS" if failures == before else "FAIL", file, m.name])
	print("%d tests, %d failed" % [total, failures])
	quit(1 if failures > 0 else 0)


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

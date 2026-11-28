class_name GameData
extends RefCounted
## Read-only game data from res://data/*.json, loaded once.

static var _cache: Dictionary = {}


static func get_json(file: String) -> Variant:
	if not _cache.has(file):
		var f := FileAccess.open("res://data/%s.json" % file, FileAccess.READ)
		assert(f != null, "missing data file %s" % file)
		_cache[file] = JSON.parse_string(f.get_as_text())
	return _cache[file]


static func balance() -> Dictionary:
	return get_json("balance")


static func enemy(id: String) -> Dictionary:
	return get_json("enemies")[id]


static func item(id: String) -> Dictionary:
	return get_json("items").get(id, {})


static func items() -> Dictionary:
	return get_json("items")


static func areas() -> Array:
	return get_json("areas")


static func area(id: int) -> Dictionary:
	for a in areas():
		if int(a["id"]) == id:
			return a
	return {}


static func skills() -> Array:
	return get_json("skills")


static func skill(id: String) -> Dictionary:
	for s in skills():
		if s["id"] == id:
			return s
	return {}


static func story() -> Dictionary:
	return get_json("story")

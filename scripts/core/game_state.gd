class_name GameState
extends RefCounted
## Everything that is saved: hero progress, items, cleared stages.

const SAVE_PATH := "user://save.json"
const SLOTS := ["weapon", "armour", "head", "charm"]

var level := 1
var xp := 0
var strength := 5
var agi := 5
var spi := 5
var stat_points := 0
var skill_points := 0
var gold := 0
var life_potions := 0
var ki_potions := 0
var gear := {"weapon": "", "armour": "", "head": "", "charm": ""}
var inventory: Array = []
var skills := {}
var cleared := {}  # area id (String) -> number of cleared stages
var ally_rank := 0
var hp := -1
var ki := -1
var seen := {}  # story cards already shown
var finished := false


static func new_game() -> GameState:
	var gs := GameState.new()
	var s: Dictionary = GameData.balance()["start"]
	gs.level = int(s["level"])
	gs.strength = int(s["str"])
	gs.agi = int(s["agi"])
	gs.spi = int(s["spi"])
	gs.gold = int(s["gold"])
	gs.life_potions = int(s["life_potions"])
	gs.ki_potions = int(s["ki_potions"])
	gs.skill_points = int(s.get("skill_points", 0))
	for slot in SLOTS:
		gs.gear[slot] = String(s["gear"][slot])
	gs.rest()
	return gs


func stats() -> Dictionary:
	return Stats.derive(self)


func rest() -> void:
	var st := stats()
	hp = st["max_hp"]
	ki = st["max_ki"]


func xp_needed() -> int:
	var b := GameData.balance()
	return int(round(float(b["xp_factor"]) * pow(level, float(b["xp_exponent"]))))


## Adds XP; returns the number of levels gained.
func add_xp(amount: int) -> int:
	var b := GameData.balance()
	var gained := 0
	xp += amount
	while level < int(b["max_level"]) and xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		gained += 1
		stat_points += int(b["points_per_level"])
		skill_points += int(b["skill_points_per_level"])
	return gained


func cleared_in(area_id: int) -> int:
	return int(cleared.get(str(area_id), 0))


func area_unlocked(area_id: int) -> bool:
	if area_id == 1:
		return true
	var prev := GameData.area(area_id - 1)
	return cleared_in(area_id - 1) >= prev["stages"].size()


func stage_unlocked(area_id: int, stage: int) -> bool:
	return area_unlocked(area_id) and stage <= cleared_in(area_id)


func mark_cleared(area_id: int, stage: int) -> void:
	cleared[str(area_id)] = max(cleared_in(area_id), stage + 1)


func highest_tier() -> int:
	var tier := 1
	for a in GameData.areas():
		if area_unlocked(int(a["id"])):
			tier = max(tier, int(a["tier"]))
	return tier


func skill_rank(id: String) -> int:
	return int(skills.get(id, 0))


func can_learn(id: String) -> bool:
	var s := GameData.skill(id)
	if s.is_empty() or skill_points <= 0 or skill_rank(id) >= 3 or level < int(s["level"]):
		return false
	# a skill needs the previous one in its branch
	var prev := ""
	for other in GameData.skills():
		if other["branch"] == s["branch"] and int(other["level"]) < int(s["level"]):
			prev = other["id"]
	return prev == "" or skill_rank(prev) > 0


func learn(id: String) -> bool:
	if not can_learn(id):
		return false
	skills[id] = skill_rank(id) + 1
	skill_points -= 1
	return true


func equip(item_id: String) -> void:
	var it := GameData.item(item_id)
	if it.is_empty() or not inventory.has(item_id):
		return
	var slot: String = it["slot"]
	inventory.erase(item_id)
	if gear[slot] != "":
		inventory.append(gear[slot])
	gear[slot] = item_id
	_clamp_pools()


func unequip(slot: String) -> void:
	if gear[slot] != "":
		inventory.append(gear[slot])
		gear[slot] = ""
		_clamp_pools()


func _clamp_pools() -> void:
	var st := stats()
	hp = clampi(hp, 1, st["max_hp"])
	ki = clampi(ki, 0, st["max_ki"])


func to_dict() -> Dictionary:
	return {
		"level": level,
		"xp": xp,
		"str": strength,
		"agi": agi,
		"spi": spi,
		"stat_points": stat_points,
		"skill_points": skill_points,
		"gold": gold,
		"life_potions": life_potions,
		"ki_potions": ki_potions,
		"gear": gear,
		"inventory": inventory,
		"skills": skills,
		"cleared": cleared,
		"ally_rank": ally_rank,
		"hp": hp,
		"ki": ki,
		"seen": seen,
		"finished": finished,
	}


static func from_dict(d: Dictionary) -> GameState:
	var gs := GameState.new()
	gs.level = int(d.get("level", 1))
	gs.xp = int(d.get("xp", 0))
	gs.strength = int(d.get("str", 5))
	gs.agi = int(d.get("agi", 5))
	gs.spi = int(d.get("spi", 5))
	gs.stat_points = int(d.get("stat_points", 0))
	gs.skill_points = int(d.get("skill_points", 0))
	gs.gold = int(d.get("gold", 0))
	gs.life_potions = int(d.get("life_potions", 0))
	gs.ki_potions = int(d.get("ki_potions", 0))
	for slot in SLOTS:
		gs.gear[slot] = String(d.get("gear", {}).get(slot, ""))
	gs.inventory = Array(d.get("inventory", []))
	gs.skills = Dictionary(d.get("skills", {}))
	gs.cleared = Dictionary(d.get("cleared", {}))
	gs.ally_rank = int(d.get("ally_rank", 0))
	gs.seen = Dictionary(d.get("seen", {}))
	gs.finished = bool(d.get("finished", false))
	gs.hp = int(d.get("hp", -1))
	gs.ki = int(d.get("ki", -1))
	if gs.hp < 0:
		gs.rest()
	return gs


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict()))
		f.close()


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func load_saved() -> GameState:
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return null
	var d: Variant = JSON.parse_string(f.get_as_text())
	return GameState.from_dict(d) if d is Dictionary else null

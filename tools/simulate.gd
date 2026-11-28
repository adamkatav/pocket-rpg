extends SceneTree
## Balance check: a simple bot plays the whole game.
## godot --headless --path . -s tools/simulate.gd -- [runs]

const SKILL_ORDER := [
	"cleave",
	"mend",
	"cleave",
	"sunder",
	"mend",
	"breath",
	"flame",
	"sunder",
	"flurry",
	"flame",
	"bond",
	"bloodletter",
	"flurry",
	"bond",
	"mend",
	"cleave",
	"bloodletter",
	"flame",
	"bond",
	"sunder"
]


func _init() -> void:
	var runs := 5
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		runs = int(args[0])
	var totals := {"fights": 0, "defeats": 0}
	for r in runs:
		var res := play(r + 1)
		totals["fights"] += res["fights"]
		totals["defeats"] += res["defeats"]
		print(
			(
				"run %d: finished=%s fights=%d defeats=%d per area=%s boss levels=%s final level=%d"
				% [
					r + 1,
					res["finished"],
					res["fights"],
					res["defeats"],
					res["per_area"],
					res["boss_levels"],
					res["level"]
				]
			)
		)
	print(
		(
			"average: %.0f fights, %.1f defeats"
			% [float(totals["fights"]) / runs, float(totals["defeats"]) / runs]
		)
	)
	quit()


func play(seed: int) -> Dictionary:
	var gs := GameState.new_game()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var fights := 0
	var defeats := 0
	var boss_levels := []
	var per_area := {}
	for area in GameData.areas():
		var aid := int(area["id"])
		var stage := 0
		var tries := 0
		while stage < area["stages"].size() and fights < 1500:
			shop(gs)
			spend(gs)
			gs.rest()
			var bt := Battle.new()
			bt.setup(gs, area["stages"][stage], rng.randi())
			while bt.phase == Battle.Phase.PLAYER:
				bt.act(choose(gs, bt))
			fights += 1
			if bt.phase == Battle.Phase.VICTORY:
				var rw := bt.rewards()
				gs.add_xp(rw["xp"])
				gs.gold += rw["gold"]
				if rw["drop"] != "":
					gs.inventory.append(rw["drop"])
				if stage == area["stages"].size() - 1:
					boss_levels.append(gs.level)
					if aid == 1:
						gs.ally_rank = 1
				gs.mark_cleared(aid, stage)
				stage += 1
				tries = 0
			else:
				defeats += 1
				per_area[aid] = int(per_area.get(aid, 0)) + 1
				gs.gold -= int(gs.gold * 0.2)
				tries += 1
				if tries >= 2 and stage > 0:
					stage -= 1  # grind the previous stage once
					tries = 0
	return {
		"finished": gs.cleared_in(5) >= 6,
		"fights": fights,
		"defeats": defeats,
		"boss_levels": boss_levels,
		"level": gs.level,
		"per_area": per_area
	}


func choose(gs: GameState, bt: Battle) -> Dictionary:
	var h := bt.hero
	if h.hp < h.max_hp * 0.35 and gs.life_potions > 0:
		return {"kind": "item", "item": "life"}
	if h.hp < h.max_hp * 0.45 and gs.skill_rank("mend") > 0 and h.ki >= 10:
		return {"kind": "skill", "id": "mend"}
	for id in ["flame", "bloodletter", "flurry", "sunder", "cleave"]:
		var r := gs.skill_rank(id)
		if r > 0 and h.ki >= int(GameData.skill(id)["ki"][r - 1]) + 6:
			return {"kind": "skill", "id": id, "target": 0}
	if h.ki < 6 and gs.skill_rank("breath") > 0:
		return {"kind": "skill", "id": "breath"}
	return {"kind": "attack", "target": 0}


func shop(gs: GameState) -> void:
	var b := GameData.balance()
	for slot in GameState.SLOTS:
		var best: String = gs.gear[slot]
		for id in GameData.items():
			var it := GameData.item(id)
			if it["slot"] != slot or it.get("unique", false) or int(it["tier"]) > gs.highest_tier():
				continue
			if score(it) > score(GameData.item(best)) and int(it["price"]) <= gs.gold:
				best = id
		if best != gs.gear[slot] and not gs.inventory.has(best) and best != "":
			gs.gold -= int(GameData.item(best)["price"])
			gs.inventory.append(best)
			gs.equip(best)
	for id in gs.inventory.duplicate():
		var it := GameData.item(id)
		if score(it) > score(GameData.item(gs.gear[it["slot"]])):
			gs.equip(id)
	var lp := int(b.get("potion_price_life", 20))
	while gs.life_potions < 3 and gs.gold >= lp:
		gs.gold -= lp
		gs.life_potions += 1


func score(it: Dictionary) -> int:
	return (
		int(it.get("atk", 0)) * 2
		+ int(it.get("def", 0)) * 2
		+ int(it.get("hp", 0)) / 4
		+ int(it.get("spirit", 0))
		+ int(it.get("agi", 0)) * 2
		+ int(it.get("str", 0)) * 3
		+ int(it.get("spi", 0)) * 2
	)


func spend(gs: GameState) -> void:
	while gs.stat_points > 0:
		gs.strength += 1
		gs.stat_points -= 1
		if gs.stat_points > 0:
			gs.agi += 1
			gs.stat_points -= 1
		if gs.stat_points > 0:
			gs.spi += 1
			gs.stat_points -= 1
	for id in SKILL_ORDER:
		if gs.skill_points <= 0:
			break
		gs.learn(id)

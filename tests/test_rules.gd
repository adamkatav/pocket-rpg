extends RefCounted
## Rules: state, levels, skills, gear, save, fights.

var runner


func test_new_game_stats() -> void:
	var gs := GameState.new_game()
	var st := gs.stats()
	runner.check(st["max_hp"] == 60 + 8 + 20, "max hp %d" % st["max_hp"])
	runner.check(st["atk"] == 4 + 10 + 3, "atk %d (base + str + Notched Knife)" % st["atk"])
	runner.check(gs.hp == st["max_hp"] and gs.ki == st["max_ki"], "starts rested")


func test_level_up_gives_points() -> void:
	var gs := GameState.new_game()
	var gained := gs.add_xp(gs.xp_needed())
	runner.check(gained == 1 and gs.level == 2, "one level from exact xp")
	runner.check(
		gs.stat_points == 3 and gs.skill_points == 2, "points per level (plus 1 at the start)"
	)


func test_skill_needs_level_points_and_previous() -> void:
	var gs := GameState.new_game()
	gs.skill_points = 0
	runner.check(not gs.can_learn("cleave"), "no skill points")
	gs.skill_points = 5
	runner.check(gs.learn("cleave"), "learn cleave at level 1")
	runner.check(not gs.can_learn("sunder"), "sunder needs level 3")
	gs.level = 3
	runner.check(gs.learn("sunder"), "sunder after cleave at level 3")
	runner.check(not gs.can_learn("focus"), "focus needs veil and level 6")


func test_equip_swaps_into_inventory() -> void:
	var gs := GameState.new_game()
	gs.inventory.append("w2")
	gs.equip("w2")
	runner.check(
		gs.gear["weapon"] == "w2" and gs.inventory.has("w1"), "old weapon goes to inventory"
	)
	runner.check(gs.stats()["atk"] == 4 + 10 + 7, "new weapon counts")


func test_save_roundtrip() -> void:
	var gs := GameState.new_game()
	gs.gold = 123
	gs.skills = {"cleave": 2}
	gs.mark_cleared(1, 2)
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())))
	runner.check(
		back.gold == 123 and back.skill_rank("cleave") == 2 and back.cleared_in(1) == 3,
		"values survive JSON"
	)


func test_unlocks() -> void:
	var gs := GameState.new_game()
	runner.check(gs.stage_unlocked(1, 0) and not gs.stage_unlocked(1, 1), "only stage 1 open")
	runner.check(not gs.area_unlocked(2), "area 2 locked")
	for i in 6:
		gs.mark_cleared(1, i)
	runner.check(gs.area_unlocked(2) and gs.highest_tier() == 2, "area 2 opens after 6 stages")


func test_fight_against_one_bandit_is_won() -> void:
	var wins := 0
	for seed in range(1, 21):
		var gs := GameState.new_game()
		var bt := Battle.new()
		bt.setup(gs, ["bandit"], seed)
		var guard := 0
		while bt.phase == Battle.Phase.PLAYER and guard < 50:
			bt.act({"kind": "attack", "target": 0})
			guard += 1
		if bt.phase == Battle.Phase.VICTORY:
			wins += 1
	runner.check(wins == 20, "fresh Ren should beat one bandit every time (won %d/20)" % wins)


func test_defeat_and_hp_sync() -> void:
	var gs := GameState.new_game()
	gs.hp = 1
	var bt := Battle.new()
	bt.setup(gs, ["betrayer"], 7)
	bt.act({"kind": "attack"})
	runner.check(bt.phase == Battle.Phase.DEFEAT, "1 hp against the last boss loses")
	runner.check(gs.hp >= 1, "state keeps at least 1 hp")


func test_no_flee_from_boss() -> void:
	var gs := GameState.new_game()
	var bt := Battle.new()
	bt.setup(gs, ["captain"], 3)
	bt.act({"kind": "flee"})
	runner.check(bt.phase == Battle.Phase.PLAYER, "cannot flee a boss")


func test_potion_heals_and_is_used() -> void:
	var gs := GameState.new_game()
	gs.hp = 10
	var bt := Battle.new()
	bt.setup(gs, ["gull"], 5)
	var before := gs.life_potions
	var ev := bt.act({"kind": "item", "item": "life"})
	runner.check(gs.life_potions == before - 1, "potion used")
	runner.check(ev[0]["type"] == "heal" and ev[0]["amount"] > 0, "heal event first")


func test_venom_poisons_over_time() -> void:
	var gs := GameState.new_game()
	gs.level = 3
	gs.skills = {"veil": 1, "venom": 1}
	var bt := Battle.new()
	bt.setup(gs, ["crab"], 11)
	bt.foes[0].agi = 0  # make sure it hits
	var ev := bt.act({"kind": "skill", "id": "venom", "target": 0})
	var dots := ev.filter(func(e: Dictionary) -> bool: return e["type"] == "dot")
	runner.check(
		dots.size() >= 1 or bt.phase == Battle.Phase.VICTORY, "poison ticks at end of round"
	)


func test_boss_drop_once() -> void:
	var gs := GameState.new_game()
	var bt := Battle.new()
	bt.setup(gs, ["captain"], 1)
	runner.check(bt.rewards()["drop"] == "u1", "captain drops his hook")
	gs.inventory.append("u1")
	runner.check(bt.rewards()["drop"] == "", "no second hook")

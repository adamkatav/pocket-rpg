class_name Battle
extends RefCounted
## Turn-based fight rules without any screen; each call returns events for the screen to play.
## Order per round: Ren, then the spirit ally, then each enemy; then poison, bleed and timers.

enum Phase { PLAYER, VICTORY, DEFEAT, FLED }


class Fighter:
	var key := ""
	var name := ""
	var side := "enemy"  # hero, ally, enemy
	var max_hp := 1
	var hp := 1
	var max_ki := 0
	var ki := 0
	var atk := 1
	var spirit := 0
	var def := 0
	var agi := 1
	var data := {}
	var effects: Array = []  # {type, amount, turns}

	func alive() -> bool:
		return hp > 0

	func effect_sum(type: String) -> float:
		var total := 0.0
		for e in effects:
			if e["type"] == type:
				total += float(e["amount"])
		return total

	func effective_def() -> float:
		return def * (1.0 - min(0.9, effect_sum("def_down")))


var rng := RandomNumberGenerator.new()
var gs: GameState
var hero: Fighter
var ally: Fighter
var foes: Array = []
var phase := Phase.PLAYER
var turn := 1
var boss := false
var b := {}


func setup(state: GameState, enemy_ids: Array, seed := 0) -> void:
	gs = state
	b = GameData.balance()
	if seed != 0:
		rng.seed = seed
	else:
		rng.randomize()
	var st := gs.stats()
	hero = Fighter.new()
	hero.key = "hero"
	hero.name = "Ren"
	hero.side = "hero"
	hero.max_hp = st["max_hp"]
	hero.hp = clampi(gs.hp, 1, hero.max_hp)
	hero.max_ki = st["max_ki"]
	hero.ki = clampi(gs.ki, 0, hero.max_ki)
	hero.atk = st["atk"]
	hero.spirit = st["spirit"]
	hero.def = st["def"]
	hero.agi = st["agi"]
	ally = null
	if gs.ally_rank > 0:
		var a: Dictionary = b["ally"]
		ally = Fighter.new()
		ally.key = "ally"
		ally.name = "Lantern Spirit"
		ally.side = "ally"
		ally.max_hp = int(a["hp"][gs.ally_rank])
		ally.hp = ally.max_hp
		var power := 1.0
		if gs.skill_rank("bond") > 0:
			power += float(GameData.skill("bond")["ally_power"][gs.skill_rank("bond") - 1])
		ally.atk = int(round(float(a["atk"][gs.ally_rank]) * power))
		ally.agi = hero.agi
		ally.data = {"heal_pct": float(a["heal_pct"][gs.ally_rank])}
	foes.clear()
	var i := 0
	for id in enemy_ids:
		var e := GameData.enemy(id)
		var f := Fighter.new()
		f.key = "foe%d" % i
		f.name = e["name"]
		f.max_hp = int(e["hp"])
		f.hp = f.max_hp
		f.atk = int(e["atk"])
		f.def = int(e["def"])
		f.agi = int(e["agi"])
		f.data = e.duplicate(true)
		f.data["id"] = id
		boss = boss or e.get("shape", "") == "boss"
		foes.append(f)
		i += 1


func living_foes() -> Array:
	return foes.filter(func(f: Fighter) -> bool: return f.alive())


func fighter(key: String) -> Fighter:
	if key == "hero":
		return hero
	if key == "ally":
		return ally
	for f in foes:
		if f.key == key:
			return f
	return null


## action: {kind: attack|skill|item|flee, target: index of foe, id: skill id, item: life|ki}
func act(action: Dictionary) -> Array:
	var ev: Array = []
	if phase != Phase.PLAYER:
		return ev
	var target := _pick_target(int(action.get("target", 0)))
	match String(action.get("kind", "attack")):
		"attack":
			_strike(hero, target, 1.0, false, ev)
		"skill":
			if not _use_skill(String(action.get("id", "")), target, ev):
				return ev  # not usable: nothing happens, still Ren's turn
		"item":
			if not _use_item(String(action.get("item", "life")), ev):
				return ev
		"flee":
			if boss:
				ev.append({"type": "text", "text": "There is no escape from this one."})
				return ev
			phase = Phase.FLED
			ev.append({"type": "fled"})
			_sync_back()
			return ev
	if _check_end(ev):
		return ev
	if ally and ally.alive():
		_ally_turn(ev)
		if _check_end(ev):
			return ev
	for f in foes:
		if f.alive() and hero.alive():
			_enemy_turn(f, ev)
	_end_of_round(ev)
	_check_end(ev)
	turn += 1
	return ev


func _pick_target(index: int) -> Fighter:
	if index >= 0 and index < foes.size() and foes[index].alive():
		return foes[index]
	var alive := living_foes()
	return alive[0] if alive.size() > 0 else null


func _strike(
	actor: Fighter, target: Fighter, mult: float, use_spirit: bool, ev: Array, label := ""
) -> int:
	if target == null or not target.alive():
		return 0
	var hit := float(b["hit_base"]) + float(b["hit_per_agi"]) * (actor.agi - target.agi)
	hit = clampf(hit, float(b["hit_min"]), float(b["hit_max"])) - target.effect_sum("dodge")
	if not use_spirit and rng.randf() * 100.0 >= hit:
		ev.append({"type": "miss", "actor": actor.key, "target": target.key, "label": label})
		return 0
	var base := float(actor.spirit if use_spirit else actor.atk)
	var dmg := base * mult * rng.randf_range(0.9, 1.1)
	if not use_spirit:
		dmg -= target.effective_def() / 2.0
	var crit_chance := (
		float(b["crit_base"]) + float(b["crit_per_agi"]) * actor.agi + actor.effect_sum("crit")
	)
	var crit := rng.randf() * 100.0 < crit_chance
	if crit:
		dmg *= float(b["crit_mult"])
	var amount := maxi(1, int(round(dmg)))
	target.hp = maxi(0, target.hp - amount)
	ev.append(
		{
			"type": "hit",
			"actor": actor.key,
			"target": target.key,
			"amount": amount,
			"crit": crit,
			"label": label
		}
	)
	if not target.alive():
		ev.append({"type": "down", "target": target.key})
	return amount


func _use_skill(id: String, target: Fighter, ev: Array) -> bool:
	var s := GameData.skill(id)
	var rank := gs.skill_rank(id)
	if s.is_empty() or rank == 0 or s["kind"] == "passive":
		return false
	var cost := int(s["ki"][rank - 1])
	if hero.ki < cost:
		ev.append({"type": "text", "text": "Not enough Ki."})
		return false
	hero.ki -= cost
	var r := rank - 1
	var name: String = s["name"]
	match String(s["kind"]):
		"damage":
			var targets: Array = living_foes() if s.get("all", false) else [target]
			for t in targets:
				for i in int(s.get("hits", 1)):
					var dealt := _strike(hero, t, float(s["mult"][r]), false, ev, name)
					if dealt > 0 and t.alive():
						if s.has("def_down"):
							t.effects.append(
								{
									"type": "def_down",
									"amount": float(s["def_down"][r]),
									"turns": int(s["turns"])
								}
							)
						if s.has("poison"):
							t.effects.append(
								{
									"type": "poison",
									"amount": maxi(1, int(dealt * float(s["poison"][r]))),
									"turns": int(s["turns"])
								}
							)
						if s.has("bleed"):
							t.effects.append(
								{
									"type": "bleed",
									"amount": maxi(1, int(dealt * float(s["bleed"][r]))),
									"turns": int(s["turns"])
								}
							)
		"spirit":
			_strike(hero, target, float(s["mult"][r]), true, ev, name)
		"buff":
			if s.has("dodge"):
				hero.effects.append(
					{"type": "dodge", "amount": float(s["dodge"][r]), "turns": int(s["turns"])}
				)
			if s.has("crit"):
				hero.effects.append(
					{"type": "crit", "amount": float(s["crit"][r]), "turns": int(s["turns"])}
				)
			ev.append({"type": "buff", "target": "hero", "label": name})
		"heal":
			var amount := mini(hero.max_hp - hero.hp, int(hero.max_hp * float(s["pct"][r])))
			hero.hp += amount
			ev.append({"type": "heal", "target": "hero", "amount": amount, "label": name})
		"ki":
			var amount := mini(hero.max_ki - hero.ki, int(hero.max_ki * float(s["pct"][r])))
			hero.ki += amount
			ev.append({"type": "ki", "target": "hero", "amount": amount, "label": name})
	return true


func _use_item(which: String, ev: Array) -> bool:
	if which == "life":
		if gs.life_potions <= 0 or hero.hp >= hero.max_hp:
			ev.append(
				{
					"type": "text",
					"text":
					"No need for that now." if gs.life_potions > 0 else "No life potions left."
				}
			)
			return false
		gs.life_potions -= 1
		var amount := mini(hero.max_hp - hero.hp, int(hero.max_hp * float(b["potion_life_pct"])))
		hero.hp += amount
		ev.append({"type": "heal", "target": "hero", "amount": amount, "label": "Life Potion"})
	else:
		if gs.ki_potions <= 0 or hero.ki >= hero.max_ki:
			ev.append(
				{
					"type": "text",
					"text": "No need for that now." if gs.ki_potions > 0 else "No Ki potions left."
				}
			)
			return false
		gs.ki_potions -= 1
		var amount := mini(hero.max_ki - hero.ki, int(hero.max_ki * float(b["potion_ki_pct"])))
		hero.ki += amount
		ev.append({"type": "ki", "target": "hero", "amount": amount, "label": "Ki Potion"})
	return true


func _ally_turn(ev: Array) -> void:
	var heal_pct: float = ally.data["heal_pct"]
	if hero.hp < hero.max_hp * 0.4 and heal_pct > 0.0:
		var amount := mini(hero.max_hp - hero.hp, int(hero.max_hp * heal_pct))
		hero.hp += amount
		ev.append(
			{
				"type": "heal",
				"actor": "ally",
				"target": "hero",
				"amount": amount,
				"label": "Lantern Glow"
			}
		)
		return
	var alive := living_foes()
	if alive.size() > 0:
		_strike(ally, alive[rng.randi_range(0, alive.size() - 1)], 1.0, false, ev)


func _enemy_turn(f: Fighter, ev: Array) -> void:
	var targets: Array = [hero]
	if ally and ally.alive() and rng.randf() < 0.3:
		targets = [ally]
	for m in f.data.get("moves", []):
		if turn % int(m["every"]) != 0:
			continue
		var name: String = m["name"]
		if m.has("heal_pct"):
			var amount := mini(f.max_hp - f.hp, int(f.max_hp * float(m["heal_pct"])))
			f.hp += amount
			ev.append(
				{"type": "heal", "actor": f.key, "target": f.key, "amount": amount, "label": name}
			)
			return
		var hit_list: Array = (
			[hero, ally] if m.get("all", false) and ally and ally.alive() else targets
		)
		for t in hit_list:
			var dealt := _strike(f, t, float(m.get("mult", 1.0)), false, ev, name)
			if dealt > 0 and t.alive():
				if m.has("poison"):
					t.effects.append({"type": "poison", "amount": int(m["poison"]), "turns": 3})
				if m.has("bleed"):
					t.effects.append({"type": "bleed", "amount": int(m["bleed"]), "turns": 3})
		return
	_strike(f, targets[0], 1.0, false, ev)


func _end_of_round(ev: Array) -> void:
	var all: Array = [hero] + foes
	if ally:
		all.append(ally)
	for f in all:
		if not f.alive():
			continue
		for e in f.effects:
			if e["type"] in ["poison", "bleed"]:
				var amount := mini(f.hp, int(e["amount"]))
				f.hp -= amount
				ev.append(
					{
						"type": "dot",
						"target": f.key,
						"amount": amount,
						"label": String(e["type"]).capitalize()
					}
				)
				if not f.alive():
					ev.append({"type": "down", "target": f.key})
					break
		for e in f.effects:
			e["turns"] = int(e["turns"]) - 1
		f.effects = f.effects.filter(func(e: Dictionary) -> bool: return int(e["turns"]) > 0)


func _check_end(ev: Array) -> bool:
	if not hero.alive():
		phase = Phase.DEFEAT
		ev.append({"type": "defeat"})
		_sync_back()
		return true
	if living_foes().is_empty():
		phase = Phase.VICTORY
		ev.append({"type": "victory"})
		_sync_back()
		return true
	return false


func _sync_back() -> void:
	gs.hp = maxi(1, hero.hp)
	gs.ki = hero.ki


## Rewards after a victory: {xp, gold, drop (item id or "")}
func rewards() -> Dictionary:
	var xp := 0
	var gold := 0
	var drop := ""
	for f in foes:
		xp += int(f.data.get("xp", 0))
		gold += int(f.data.get("gold", 0))
		var d := String(f.data.get("drop", ""))
		if d != "" and not gs.inventory.has(d) and not gs.gear.values().has(d):
			drop = d
	return {"xp": xp, "gold": gold, "drop": drop}

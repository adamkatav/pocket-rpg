extends Screen
## Ren: attributes, gear, skills.

var tab := "stats"
var pending := {"strength": 0, "agi": 0, "spi": 0}
var picked_skill := ""
var gear_slot := ""
var info: Label


func build() -> void:
	label("Ren", 22)
	status_line()
	var tabs := hbox()
	for t in ["stats", "gear", "skills"]:
		var tb := button(t.capitalize(), func() -> void: main.show_hero(t), tabs, 40)
		tb.disabled = t == tab
	match tab:
		"stats":
			_stats()
		"gear":
			_gear()
		"skills":
			_skills()
	button("Back to the shrine", main.show_hub)


func _stats() -> void:
	var g := gs()
	var st := g.stats()
	var left: int = g.stat_points - pending["strength"] - pending["agi"] - pending["spi"]
	label("Stat points: %d" % left, 15, UiTheme.GOLD if left > 0 else UiTheme.DIM)
	var rows := [
		["strength", "Strength", "damage, life", g.strength],
		["agi", "Agility", "hit, dodge, critical", g.agi],
		["spi", "Spirit", "skill power, Ki", g.spi]
	]
	for r in rows:
		var h := hbox()
		var key: String = r[0]
		var extra: int = pending[key]
		var added := " (+%d)" % extra if extra > 0 else ""
		label("%s %d%s\n%s" % [r[1], r[3], added, r[2]], 15, UiTheme.TEXT, h)
		var plus := button(
			"+",
			func() -> void:
				pending[key] += 1
				_rebuild(),
			h,
			48
		)
		plus.custom_minimum_size = Vector2(56, 48)
		plus.size_flags_horizontal = Control.SIZE_SHRINK_END
		plus.disabled = left <= 0
	if pending.values().any(func(v: int) -> bool: return v > 0):
		var h2 := hbox()
		button(
			"Apply",
			func() -> void: confirm("Spend stat points?", "This cannot be undone.", _apply),
			h2
		)
		button(
			"Reset",
			func() -> void:
				pending = {"strength": 0, "agi": 0, "spi": 0}
				_rebuild(),
			h2
		)
	label(
		(
			"Attack %d   Spirit %d   Defence %d\nMax life %d   Max Ki %d"
			% [st["atk"], st["spirit"], st["def"], st["max_hp"], st["max_ki"]]
		),
		14,
		UiTheme.DIM
	)
	label("XP %d / %d" % [g.xp, g.xp_needed()], 13, UiTheme.DIM)


func _apply() -> void:
	var g := gs()
	g.strength += pending["strength"]
	g.agi += pending["agi"]
	g.spi += pending["spi"]
	g.stat_points -= pending["strength"] + pending["agi"] + pending["spi"]
	pending = {"strength": 0, "agi": 0, "spi": 0}
	main.save()
	_rebuild()


func _rebuild() -> void:
	main.show_hero(tab, self)


func _gear() -> void:
	var g := gs()
	for slot in GameState.SLOTS:
		var b := button(
			"%s: %s" % [slot.capitalize(), item_text(g.gear[slot])],
			func() -> void:
				gear_slot = slot if gear_slot != slot else ""
				_rebuild(),
			null,
			48
		)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		if gear_slot == slot:
			var list := VBoxContainer.new()
			root.add_child(list)
			var found := false
			for id in g.inventory:
				if GameData.item(id)["slot"] == slot:
					found = true
					var e := button(
						"  Equip " + item_text(id),
						func() -> void:
							g.equip(id)
							main.save()
							_rebuild(),
						list,
						44
					)
					e.alignment = HORIZONTAL_ALIGNMENT_LEFT
					e.clip_text = true
			if g.gear[slot] != "" and slot != "weapon":
				button(
					"  Take off",
					func() -> void:
						g.unequip(slot)
						main.save()
						_rebuild(),
					list,
					44
				)
			if not found:
				label(
					"  Nothing else for this slot. Buy gear at the merchant.", 13, UiTheme.DIM, list
				)
	spacer()


func _skills() -> void:
	var g := gs()
	label(
		"Skill points: %d" % g.skill_points, 15, UiTheme.GOLD if g.skill_points > 0 else UiTheme.DIM
	)
	info = label("Tap a skill to see it. Tap it again to learn it.", 13, UiTheme.DIM)
	var cols := hbox()
	for branch in ["Blade", "Shadow", "Spirit"]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(col)
		label(branch, 14, UiTheme.DIM, col).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for s in GameData.skills():
			if s["branch"] != branch:
				continue
			var id: String = s["id"]
			var rank := g.skill_rank(id)
			var b := button(
				"%s\n%s" % [s["name"], ["-", "I", "II", "III"][rank]],
				func() -> void: _tap_skill(id),
				col,
				64
			)
			b.add_theme_font_size_override("font_size", 12)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if rank == 0 and not g.can_learn(id):
				b.modulate = Color(1, 1, 1, 0.45)
			if picked_skill == id:
				b.add_theme_stylebox_override("normal", UiTheme.box(Color("2c2735"), UiTheme.GOLD))
	if picked_skill != "":
		_describe(picked_skill)
	spacer()


func _describe(id: String) -> void:
	var g := gs()
	var s := GameData.skill(id)
	var rank := g.skill_rank(id)
	var why := ""
	if rank >= 3:
		why = "Fully learned."
	elif g.level < int(s["level"]):
		why = "Needs level %d." % int(s["level"])
	elif g.skill_points <= 0:
		why = "No skill points."
	elif not g.can_learn(id):
		why = "Learn the skill above it first."
	else:
		why = "Tap again to learn rank %d." % (rank + 1)
	var cost := "" if s["kind"] == "passive" else "  Ki %d." % int(s["ki"][mini(rank, 2)])
	info.text = "%s: %s%s  %s" % [s["name"], s["text"], cost, why]


func _tap_skill(id: String) -> void:
	if picked_skill != id:
		picked_skill = id
		_rebuild()
		return
	var g := gs()
	if not g.can_learn(id):
		_describe(id)
		return
	var s := GameData.skill(id)
	confirm(
		s["name"],
		"Learn rank %d? Uses 1 skill point." % (g.skill_rank(id) + 1),
		func() -> void:
			g.learn(id)
			main.save()
			_rebuild()
	)


func back() -> bool:
	if not super.back():
		main.show_hub()
	return true

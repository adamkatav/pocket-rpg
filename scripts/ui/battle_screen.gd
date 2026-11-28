extends Screen
## Side-view fight: battlefield on top, commands at the bottom.

var area_id := 1
var stage := 0
var battle: Battle
var field: Control
var figures := {}  # fighter key -> Figure
var hp_bars := {}  # fighter key -> ProgressBar
var target := 0
var busy := false
var log_label: Label
var hero_hp: ProgressBar
var hero_ki: ProgressBar
var hero_text: Label
var commands: VBoxContainer


func build() -> void:
	allow_update_notice = false
	var area := GameData.area(area_id)
	battle = Battle.new()
	battle.setup(gs(), area["stages"][stage])
	var top := hbox()
	label(
		"%s - %s %d" % [area["name"], "Boss" if battle.boss else "Stage", stage + 1],
		14,
		UiTheme.DIM,
		top
	)
	field = Control.new()
	field.custom_minimum_size = Vector2(0, 300)
	field.clip_contents = true
	root.add_child(field)
	var bg := ColorRect.new()
	bg.color = Color(area["color"])
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(bg)
	var ground := ColorRect.new()
	ground.color = Color(area["color"]).darkened(0.35)
	ground.anchor_top = 0.82
	ground.anchor_right = 1.0
	ground.anchor_bottom = 1.0
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(ground)
	log_label = label("", 14, UiTheme.TEXT)
	log_label.custom_minimum_size = Vector2(0, 40)
	var st := hbox()
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st.add_child(v)
	hero_text = label("", 13, UiTheme.DIM, v)
	hero_hp = bar(0, 1, UiTheme.ACCENT, v, 12)
	hero_ki = bar(0, 1, UiTheme.KI, v, 8)
	commands = VBoxContainer.new()
	commands.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(commands)
	_place_fighters.call_deferred()
	_refresh()
	_main_commands()
	log_label.text = "Tap an enemy to target it."


func _place_fighters() -> void:
	var w := field.size.x
	var h := field.size.y
	_add_figure(
		battle.hero, "hero", Color("2a3350"), Vector2(w * 0.22, h * 0.78), Vector2(54, 92), 1
	)
	if battle.ally:
		_add_figure(
			battle.ally, "ally", Color("e8c46a"), Vector2(w * 0.1, h * 0.42), Vector2(44, 44), 1
		)
	var n := battle.foes.size()
	for i in n:
		var f: Battle.Fighter = battle.foes[i]
		var big: bool = f.data.get("shape", "") == "boss"
		var fsize := Vector2(110, 150) if big else Vector2(58, 84)
		var y := h * 0.78
		var x := w * 0.74
		if n == 2:
			x = w * (0.62 + 0.22 * i)
			y = h * (0.62 + 0.16 * i)
		elif n == 3:
			x = w * [0.6, 0.84, 0.72][i]
			y = h * [0.5, 0.62, 0.82][i]
		_add_figure(
			f, f.data.get("shape", "tall"), Color(f.data["color"]), Vector2(x, y), fsize, -1, i
		)
	_select(0)


func _add_figure(
	f: Battle.Fighter,
	shape: String,
	color: Color,
	foot: Vector2,
	fsize: Vector2,
	facing: int,
	index := -1
) -> void:
	var fig := Figure.new()
	fig.shape = shape
	fig.color = color
	fig.facing = facing
	fig.size = fsize
	fig.position = foot - Vector2(fsize.x / 2, fsize.y)
	field.add_child(fig)
	figures[f.key] = fig
	var hpb := ProgressBar.new()
	hpb.show_percentage = false
	hpb.max_value = f.max_hp
	hpb.value = f.hp
	hpb.size = Vector2(fsize.x, 6)
	hpb.position = fig.position - Vector2(0, 12)
	hpb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(hpb)
	hp_bars[f.key] = hpb
	if index >= 0:
		var name := Label.new()
		name.text = f.name
		name.add_theme_font_size_override("font_size", 11)
		name.add_theme_color_override("font_color", UiTheme.DIM)
		name.position = hpb.position - Vector2(0, 16)
		name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		field.add_child(name)
		fig.gui_input.connect(
			func(e: InputEvent) -> void:
				if (
					e is InputEventMouseButton and e.pressed
					or e is InputEventScreenTouch and e.pressed
				):
					_select(index)
		)


func _select(index: int) -> void:
	if index < 0 or index >= battle.foes.size() or not battle.foes[index].alive():
		var alive := battle.living_foes()
		if alive.is_empty():
			return
		index = battle.foes.find(alive[0])
	target = index
	for i in battle.foes.size():
		var fig: Figure = figures[battle.foes[i].key]
		fig.selected = i == target
		fig.queue_redraw()


func _refresh() -> void:
	var h := battle.hero
	hero_text.text = (
		"Ren  %d/%d life   %d/%d Ki   potions %d/%d"
		% [h.hp, h.max_hp, h.ki, h.max_ki, gs().life_potions, gs().ki_potions]
	)
	hero_hp.max_value = h.max_hp
	hero_hp.value = h.hp
	hero_ki.max_value = max(1, h.max_ki)
	hero_ki.value = h.ki
	for key in hp_bars:
		var f := battle.fighter(key)
		if f:
			hp_bars[key].value = f.hp


func _clear_commands() -> void:
	for c in commands.get_children():
		c.queue_free()


func _main_commands() -> void:
	_clear_commands()
	var r1 := hbox(commands)
	button("Attack", func() -> void: _do({"kind": "attack"}), r1, 56)
	button("Skills", _skill_commands, r1, 56)
	var r2 := hbox(commands)
	button("Items", _item_commands, r2, 56)
	var flee := button(
		"Flee",
		func() -> void:
			confirm(
				"Flee?", "You return to the gate. No reward.", func() -> void: _do({"kind": "flee"})
			),
		r2,
		56
	)
	flee.disabled = battle.boss


func _skill_commands() -> void:
	_clear_commands()
	var list := scroll_list(commands)
	var any := false
	for s in GameData.skills():
		var rank := gs().skill_rank(s["id"])
		if rank == 0 or s["kind"] == "passive":
			continue
		any = true
		var cost := int(s["ki"][rank - 1])
		var id: String = s["id"]
		var b := button(
			"%s %s   %d Ki" % [s["name"], ["", "I", "II", "III"][rank], cost],
			func() -> void: _do({"kind": "skill", "id": id}),
			list,
			46
		)
		b.disabled = battle.hero.ki < cost
	if not any:
		label("No skills yet. Learn them at the shrine (Ren > Skills).", 13, UiTheme.DIM, list)
	button("Back", _main_commands, commands, 46)


func _item_commands() -> void:
	_clear_commands()
	var g := gs()
	var a := button(
		"Life Potion (%d)" % g.life_potions,
		func() -> void: _do({"kind": "item", "item": "life"}),
		commands,
		52
	)
	a.disabled = g.life_potions <= 0
	var k := button(
		"Ki Potion (%d)" % g.ki_potions,
		func() -> void: _do({"kind": "item", "item": "ki"}),
		commands,
		52
	)
	k.disabled = g.ki_potions <= 0
	button("Back", _main_commands, commands, 46)


func _do(action: Dictionary) -> void:
	if busy:
		return
	busy = true
	action["target"] = target
	_clear_commands()
	var events := battle.act(action)
	await _play(events)
	busy = false
	match battle.phase:
		Battle.Phase.PLAYER:
			_select(target)
			_main_commands()
		Battle.Phase.VICTORY:
			_victory()
		Battle.Phase.DEFEAT:
			_defeat()
		Battle.Phase.FLED:
			main.save()
			main.show_gate(area_id)


func _play(events: Array) -> void:
	for e in events:
		var fig: Figure = figures.get(e.get("target", ""))
		var who: String = _name(e.get("actor", ""))
		var label_text: String = e.get("label", "")
		match String(e["type"]):
			"hit":
				await _lunge(e["actor"], e["target"])
				_float(
					fig,
					"%d%s" % [e["amount"], "!" if e["crit"] else ""],
					UiTheme.GOLD if e["crit"] else Color.WHITE
				)
				_flash(fig)
				log_label.text = (
					"%s%s hits %s for %d%s."
					% [
						who,
						" (%s)" % label_text if label_text else "",
						_name(e["target"]),
						e["amount"],
						" - critical" if e["crit"] else ""
					]
				)
			"miss":
				await _lunge(e["actor"], e["target"])
				_float(fig, "miss", UiTheme.DIM)
				log_label.text = "%s misses." % who
			"heal":
				_float(fig, "+%d" % e["amount"], UiTheme.GOOD)
				log_label.text = (
					"%s: %s recovers %d life." % [label_text, _name(e["target"]), e["amount"]]
				)
			"ki":
				_float(fig, "+%d Ki" % e["amount"], UiTheme.KI)
				log_label.text = "%s: %d Ki." % [label_text, e["amount"]]
			"buff":
				_float(fig, label_text, UiTheme.KI)
				log_label.text = "Ren uses %s." % label_text
			"dot":
				_float(fig, "%d" % e["amount"], Color("9bd36b"))
				log_label.text = (
					"%s takes %d from %s."
					% [_name(e["target"]), e["amount"], label_text.to_lower()]
				)
			"down":
				if fig:
					var tw := create_tween()
					tw.tween_property(fig, "modulate", Color(1, 1, 1, 0.15), 0.3)
				log_label.text = "%s falls." % _name(e["target"])
			"text":
				log_label.text = e["text"]
			"victory", "defeat", "fled":
				pass
		_refresh()
		await get_tree().create_timer(0.42).timeout


func _name(key: String) -> String:
	var f := battle.fighter(key)
	return f.name if f else ""


func _lunge(actor: String, target_key: String) -> void:
	var a: Figure = figures.get(actor)
	var t: Figure = figures.get(target_key)
	if a == null or t == null:
		return
	var start := a.position
	var dir := signf(t.position.x - a.position.x)
	var tw := create_tween()
	tw.tween_property(a, "position", start + Vector2(dir * 26, 0), 0.1)
	tw.tween_property(a, "position", start, 0.12)
	await tw.finished


func _flash(fig: Figure) -> void:
	if fig == null:
		return
	fig.modulate = Color(3, 3, 3, 1)
	var tw := create_tween()
	tw.tween_property(fig, "modulate", Color.WHITE, 0.25)


func _float(fig: Figure, text: String, color: Color) -> void:
	if fig == null:
		return
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.position = fig.position + Vector2(fig.size.x / 2 - 10, -24)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position", l.position - Vector2(0, 28), 0.7)
	tw.parallel().tween_property(l, "modulate", Color(1, 1, 1, 0), 0.7)
	tw.tween_callback(l.queue_free)


func _victory() -> void:
	var g := gs()
	var rw := battle.rewards()
	var area := GameData.area(area_id)
	var boss_cleared: bool = stage == area["stages"].size() - 1
	g.gold += int(rw["gold"])
	var levels := g.add_xp(int(rw["xp"]))
	if rw["drop"] != "":
		g.inventory.append(rw["drop"])
	g.mark_cleared(area_id, stage)
	var unlocked_ally := false
	if (
		boss_cleared
		and area_id == int(GameData.balance()["ally"]["unlock_after_area"])
		and g.ally_rank == 0
	):
		g.ally_rank = 1
		unlocked_ally = true
	if boss_cleared and area_id == GameData.areas().size():
		g.finished = true
	main.save()
	_clear_commands()
	var lines := ["Victory.", "+%d XP   +%d gold" % [rw["xp"], rw["gold"]]]
	if levels > 0:
		lines.append("Level up! Ren is level %d. Spend points at the shrine." % g.level)
	if rw["drop"] != "":
		lines.append("Found: %s" % item_text(rw["drop"]))
	if unlocked_ally:
		lines.append("A lantern spirit now follows you.")
	label("\n".join(lines), 15, UiTheme.GOOD, commands)
	button(
		"Continue",
		func() -> void:
			if boss_cleared:
				main.show_area_outro(area_id)
			else:
				main.show_gate(area_id),
		commands,
		56
	)


func _defeat() -> void:
	var g := gs()
	var lost := int(g.gold * float(GameData.balance()["defeat_gold_loss"]))
	g.gold -= lost
	g.rest()
	main.save()
	_clear_commands()
	label(
		"You fade into the grey... and wake at the shrine.\nLost %d gold." % lost,
		15,
		UiTheme.ACCENT,
		commands
	)
	button("Return to the shrine", main.show_hub, commands, 56)


func back() -> bool:
	super.back()
	return true  # no leaving a fight by the Back key; use Flee

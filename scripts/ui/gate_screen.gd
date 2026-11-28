extends Screen
## Choose an area, then a stage.

var area_id := 0


func build() -> void:
	var g := gs()
	if area_id == 0:
		label("The Gate", 22)
		status_line()
		var list := scroll_list()
		for a in GameData.areas():
			var aid := int(a["id"])
			var done := g.cleared_in(aid)
			var total: int = a["stages"].size()
			var text := "%d. %s   %d/%d" % [aid, a["name"], mini(done, total), total]
			var b := button(
				text if g.area_unlocked(aid) else "%d. ???" % aid,
				func() -> void: main.show_gate(aid),
				list,
				52
			)
			b.disabled = not g.area_unlocked(aid)
		button("Back to the shrine", main.show_hub)
		return
	var area := GameData.area(area_id)
	label(area["name"], 22)
	status_line()
	var stages := scroll_list()
	for i in area["stages"].size():
		var names := []
		for id in area["stages"][i]:
			names.append(GameData.enemy(id)["name"])
		var boss: bool = i == area["stages"].size() - 1
		var mark := "  (cleared)" if i < g.cleared_in(area_id) else ""
		var title := "%s %d%s\n%s" % ["Boss" if boss else "Stage", i + 1, mark, ", ".join(names)]
		var stage: int = i
		var b := button(title, func() -> void: main.start_battle(area_id, stage), stages, 60)
		b.disabled = not g.stage_unlocked(area_id, i)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button("Back", func() -> void: main.show_gate(0))


func back() -> bool:
	if super.back():
		return true
	if area_id != 0:
		main.show_gate(0)
	else:
		main.show_hub()
	return true

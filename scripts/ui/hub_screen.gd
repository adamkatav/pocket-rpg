extends Screen
## The Lantern Shrine: rest, gate, merchant, Ren, spirit.


func build() -> void:
	var g := gs()
	label("The Lantern Shrine", 22)
	status_line()
	label("A single lantern burns. The keeper waits in silence.", 13, UiTheme.DIM)
	spacer()
	var st := g.stats()
	var full: bool = g.hp >= st["max_hp"] and g.ki >= st["max_ki"]
	var rest := button(
		"Rest at the shrine" if not full else "Rested",
		func() -> void:
			g.rest()
			main.save()
			main.show_hub()
	)
	rest.disabled = full
	button("The Gate", main.show_gate, null, 56)
	button("Merchant", main.show_merchant)
	var badge := ""
	if g.stat_points > 0 or g.skill_points > 0:
		badge = "  (points to spend)"
	button("Ren" + badge, main.show_hero)
	var spirit := button(
		"Lantern Spirit" if g.ally_rank > 0 else "Lantern Spirit (locked)", main.show_spirit
	)
	spirit.disabled = g.ally_rank == 0
	spacer()


func back() -> bool:
	if not super.back():
		main.show_title()
	return true

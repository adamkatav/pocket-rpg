extends Screen
## The lantern spirit ally: see it and upgrade it.


func build() -> void:
	var g := gs()
	var a: Dictionary = GameData.balance()["ally"]
	label("Lantern Spirit", 22)
	label("%d gold" % g.gold, 15, UiTheme.GOLD)
	var fig := Figure.new()
	fig.shape = "ally"
	fig.color = Color("e8c46a")
	fig.custom_minimum_size = Vector2(0, 120)
	root.add_child(fig)
	var r := g.ally_rank
	label(
		(
			"Rank %d\nLife %d   Attack %d   Heals Ren by %d%% when he is low."
			% [r, int(a["hp"][r]), int(a["atk"][r]), int(float(a["heal_pct"][r]) * 100)]
		),
		15
	)
	label("It fights at your side and acts after you each round.", 13, UiTheme.DIM)
	spacer()
	if r < a["upgrade_cost"].size() - 1:
		var cost := int(a["upgrade_cost"][r + 1])
		var up := button(
			"Strengthen to rank %d  (%dg)" % [r + 1, cost],
			func() -> void:
				confirm(
					"Strengthen the spirit?",
					"Costs %d gold." % cost,
					func() -> void:
						g.gold -= cost
						g.ally_rank += 1
						main.save()
						main.show_spirit()
				)
		)
		up.disabled = g.gold < cost
	else:
		label("The spirit is as strong as it can be.", 14, UiTheme.DIM)
	button("Back to the shrine", main.show_hub)


func back() -> bool:
	if not super.back():
		main.show_hub()
	return true

extends Screen
## Buy and sell. First tap shows an item, a second tap asks to buy or sell it.

var tab := "buy"
var picked := ""
var info: Label


func build() -> void:
	var g := gs()
	label("Merchant", 22)
	label(
		"%d gold   |   Life potions %d   Ki potions %d" % [g.gold, g.life_potions, g.ki_potions],
		14,
		UiTheme.GOLD
	)
	var tabs := hbox()
	for t in ["buy", "sell", "potions"]:
		var tb := button(
			t.capitalize(),
			func() -> void:
				tab = t
				picked = ""
				main.show_merchant(tab),
			tabs,
			40
		)
		tb.disabled = t == tab
	info = label(
		"Tap an item to see it. Tap it again to %s." % ("sell" if tab == "sell" else "buy"),
		13,
		UiTheme.DIM
	)
	var list := scroll_list()
	var b := GameData.balance()
	match tab:
		"buy":
			for id in GameData.items():
				var it := GameData.item(id)
				if (
					it.get("unique", false)
					or int(it["tier"]) > g.highest_tier()
					or int(it["price"]) == 0
				):
					continue
				if g.inventory.has(id) or g.gear.values().has(id):
					continue
				_entry(
					list,
					id,
					"%s   %dg" % [item_text(id), int(it["price"])],
					int(it["price"]) > g.gold,
					_buy
				)
		"sell":
			for id in g.inventory:
				var price := int(GameData.item(id)["price"] * float(b["sell_factor"]))
				_entry(list, id, "%s   +%dg" % [item_text(id), price], false, _sell)
			if g.inventory.is_empty():
				label("Nothing to sell. Equipped gear cannot be sold.", 13, UiTheme.DIM, list)
		"potions":
			_entry(
				list,
				"life",
				"Life Potion (heals 50%%)   %dg" % int(b["potion_price_life"]),
				int(b["potion_price_life"]) > g.gold or g.life_potions >= int(b["potion_max"]),
				_buy_potion
			)
			_entry(
				list,
				"ki",
				"Ki Potion (restores 50%% Ki)   %dg" % int(b["potion_price_ki"]),
				int(b["potion_price_ki"]) > g.gold or g.ki_potions >= int(b["potion_max"]),
				_buy_potion
			)
	button("Back to the shrine", main.show_hub)


func _entry(list: Node, id: String, text: String, disabled: bool, act: Callable) -> void:
	var b := button(text, func() -> void: _tap(id, act), list, 52)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = disabled
	b.clip_text = true


func _tap(id: String, act: Callable) -> void:
	if picked != id:
		picked = id
		var it := GameData.item(id)
		if not it.is_empty():
			info.text = (
				"%s - %s slot. Tap again to %s."
				% [item_text(id), it["slot"], "sell" if tab == "sell" else "buy"]
			)
		else:
			info.text = "Tap again to buy."
		return
	act.call(id)


func _buy(id: String) -> void:
	var it := GameData.item(id)
	confirm(
		it["name"],
		"Buy for %d gold?" % int(it["price"]),
		func() -> void:
			var g := gs()
			if g.gold >= int(it["price"]):
				g.gold -= int(it["price"])
				g.inventory.append(id)
				main.save()
			main.show_merchant(tab)
	)


func _sell(id: String) -> void:
	var price := int(GameData.item(id)["price"] * float(GameData.balance()["sell_factor"]))
	confirm(
		GameData.item(id)["name"],
		"Sell for %d gold?" % price,
		func() -> void:
			var g := gs()
			g.inventory.erase(id)
			g.gold += price
			main.save()
			main.show_merchant(tab)
	)


func _buy_potion(which: String) -> void:
	var price := int(GameData.balance()["potion_price_" + which])
	confirm(
		"%s Potion" % which.capitalize(),
		"Buy for %d gold?" % price,
		func() -> void:
			var g := gs()
			if g.gold >= price:
				g.gold -= price
				if which == "life":
					g.life_potions += 1
				else:
					g.ki_potions += 1
				main.save()
			main.show_merchant(tab)
	)


func back() -> bool:
	if not super.back():
		main.show_hub()
	return true

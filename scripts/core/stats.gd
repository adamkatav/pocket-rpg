class_name Stats
extends RefCounted
## Derived hero numbers from attributes, level and gear (formulas in docs/systems.md).


static func derive(gs: GameState) -> Dictionary:
	var b := GameData.balance()
	var bonus := {"atk": 0, "def": 0, "hp": 0, "ki": 0, "spirit": 0, "agi": 0, "str": 0, "spi": 0}
	for slot in GameState.SLOTS:
		var it := GameData.item(gs.gear[slot])
		for k in bonus.keys():
			bonus[k] += int(it.get(k, 0))
	var str_total: int = gs.strength + bonus["str"]
	var agi_total: int = gs.agi + bonus["agi"]
	var spi_total: int = gs.spi + bonus["spi"]
	return {
		"str": str_total,
		"agi": agi_total,
		"spi": spi_total,
		"max_hp":
		(
			int(b["hp_base"])
			+ int(b["hp_per_level"]) * gs.level
			+ int(b["hp_per_str"]) * str_total
			+ bonus["hp"]
		),
		"max_ki": int(b["ki_base"]) + int(b["ki_per_spi"]) * spi_total + bonus["ki"],
		"atk": int(b["atk_base"]) + int(b["atk_per_str"]) * str_total + bonus["atk"],
		"spirit": int(b["spirit_per_spi"]) * spi_total + bonus["spirit"],
		"def": bonus["def"],
	}

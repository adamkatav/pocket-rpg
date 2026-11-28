extends Screen
## Title: continue or start a new game.


func build() -> void:
	spacer()
	label("THE HOLLOW", 34, UiTheme.TEXT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label("a ninja's way back", 15, UiTheme.DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spacer()
	if GameState.has_save():
		button("Continue", func() -> void: main.continue_game())
		button(
			"New game",
			func() -> void:
				confirm("New game?", "Your saved progress will be replaced.", main.new_game)
		)
	else:
		button("Begin", main.new_game)
	var v: Variant = (
		GameData.get_json("version") if FileAccess.file_exists("res://data/version.json") else {}
	)
	var build := (
		"build %d" % int(v.get("build", 0)) if v is Dictionary and v.has("build") else "dev build"
	)
	label("placeholder art - %s" % build, 11, UiTheme.DIM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

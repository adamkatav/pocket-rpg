extends Control
## Holds the game state and switches between screens.

const TITLE := preload("res://scripts/ui/title_screen.gd")
const STORY := preload("res://scripts/ui/story_screen.gd")
const HUB := preload("res://scripts/ui/hub_screen.gd")
const GATE := preload("res://scripts/ui/gate_screen.gd")
const BATTLE := preload("res://scripts/ui/battle_screen.gd")
const HERO := preload("res://scripts/ui/hero_screen.gd")
const MERCHANT := preload("res://scripts/ui/merchant_screen.gd")
const SPIRIT := preload("res://scripts/ui/spirit_screen.gd")

var gs: GameState
var current: Screen


func _ready() -> void:
	theme = UiTheme.build()
	print("pocket-rpg ready, viewport %s" % get_viewport_rect().size)
	WebBridge.hook_back(
		func() -> void:
			if current:
				current.back()
	)
	WebBridge.watch_updates()
	var t := Timer.new()
	t.wait_time = 3.0
	t.autostart = true
	t.timeout.connect(_check_update)
	add_child(t)
	show_title()


func _check_update() -> void:
	if current and WebBridge.update_ready():
		current.show_update_notice()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and current:
		current.back()
		get_viewport().set_input_as_handled()


func _open(script: GDScript, configure := Callable()) -> Screen:
	if current:
		current.queue_free()
	var s: Screen = script.new()
	if configure.is_valid():
		configure.call(s)
	add_child(s)
	s.setup(self)
	current = s
	return s


func save() -> void:
	if gs:
		gs.save()


func show_title() -> void:
	_open(TITLE)


func new_game() -> void:
	gs = GameState.new_game()
	save()
	_story(GameData.story()["intro"], func() -> void: _area_intro_or(1, show_hub), "intro")


func continue_game() -> void:
	gs = GameState.load_saved()
	if gs == null:
		new_game()
		return
	show_hub()


func _story(lines: Array, done: Callable, seen_key := "") -> void:
	if seen_key != "":
		gs.seen[seen_key] = true
		save()
	_open(
		STORY,
		func(s: Screen) -> void:
			s.lines = lines
			s.done = done
	)


func _area_intro_or(area_id: int, next: Callable) -> void:
	var key := "area_intro_%d" % area_id
	if gs.seen.has(key):
		next.call()
		return
	_story([GameData.story()["area_intro"][str(area_id)]], next, key)


func show_hub() -> void:
	_open(HUB)


func show_gate(area_id := 0) -> void:
	if area_id > 0 and not gs.seen.has("area_intro_%d" % area_id):
		_area_intro_or(area_id, func() -> void: show_gate(area_id))
		return
	_open(GATE, func(s: Screen) -> void: s.area_id = area_id)


func start_battle(area_id: int, stage: int) -> void:
	_open(
		BATTLE,
		func(s: Screen) -> void:
			s.area_id = area_id
			s.stage = stage
	)


func show_area_outro(area_id: int) -> void:
	var lines := [GameData.story()["area_outro"][str(area_id)]]
	if area_id == GameData.areas().size():
		lines += GameData.story()["ending"]
	_story(lines, show_hub, "area_outro_%d" % area_id)


func show_hero(tab := "stats", previous: Screen = null) -> void:
	_open(
		HERO,
		func(s: Screen) -> void:
			s.tab = tab
			if previous and previous.tab == tab:
				s.pending = previous.pending
				s.picked_skill = previous.picked_skill
				s.gear_slot = previous.gear_slot
	)


func show_merchant(tab := "buy") -> void:
	_open(MERCHANT, func(s: Screen) -> void: s.tab = tab)


func show_spirit() -> void:
	_open(SPIRIT)

class_name Screen
extends Control
## Base for all screens: background, padded column, helpers, confirm dialog.

var main: Node
var allow_update_notice := true  # off during fights: a reload would lose the fight
var root: VBoxContainer
var _overlay: Control


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)


func setup(owner_main: Node) -> void:
	main = owner_main
	var bg := ColorRect.new()
	bg.color = UiTheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	add_child(margin)
	root = VBoxContainer.new()
	margin.add_child(root)
	build()


## A new version was deployed: offer a reload (keeps the save; it is on disk).
func show_update_notice() -> void:
	if has_node("UpdateNotice") or not allow_update_notice:
		return
	var b := Button.new()
	b.name = "UpdateNotice"
	b.text = "New version ready - tap to reload"
	b.add_theme_stylebox_override("normal", UiTheme.box(Color("2a3a2c"), UiTheme.GOOD))
	b.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	b.offset_top = -44
	b.pressed.connect(WebBridge.switch_to_update)
	add_child(b)


func build() -> void:
	pass


func gs() -> GameState:
	return main.gs


func label(
	text: String, font_size := 15, color := UiTheme.TEXT, parent: Node = null, wrap := true
) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	var holder: Node = parent if parent else root
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if holder is HBoxContainer:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # a wrapping label needs width in a row
	holder.add_child(l)
	return l


func button(text: String, action: Callable, parent: Node = null, height := 48) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true  # long text must not widen the screen
	b.pressed.connect(action)
	(parent if parent else root).add_child(b)
	return b


func hbox(parent: Node = null) -> HBoxContainer:
	var h := HBoxContainer.new()
	(parent if parent else root).add_child(h)
	return h


func spacer(parent: Node = null) -> Control:
	var s := Control.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(parent if parent else root).add_child(s)
	return s


func scroll_list(parent: Node = null) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	(parent if parent else root).add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	return v


func bar(
	value: float, max_value: float, color: Color, parent: Node = null, height := 10
) -> ProgressBar:
	var p := ProgressBar.new()
	p.max_value = max(1.0, max_value)
	p.value = value
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, height)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fill := UiTheme.box(color, color, 3)
	fill.set_content_margin_all(0)
	p.add_theme_stylebox_override("fill", fill)
	(parent if parent else root).add_child(p)
	return p


## Hero line used at the top of hub screens.
func status_line() -> void:
	var g := gs()
	var st := g.stats()
	var h := hbox()
	label("Ren  Lv %d" % g.level, 15, UiTheme.TEXT, h, false).size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)
	label("%d gold" % g.gold, 15, UiTheme.GOLD, h, false)
	var bars := hbox()
	var v1 := VBoxContainer.new()
	v1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.add_child(v1)
	label("Life %d/%d" % [g.hp, st["max_hp"]], 12, UiTheme.DIM, v1, false)
	bar(g.hp, st["max_hp"], UiTheme.ACCENT, v1)
	var v2 := VBoxContainer.new()
	v2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.add_child(v2)
	label("Ki %d/%d" % [g.ki, st["max_ki"]], 12, UiTheme.DIM, v2, false)
	bar(g.ki, st["max_ki"], UiTheme.KI, v2)


## Modal Yes/No question. Back or "No" closes it.
func confirm(title: String, text: String, yes: Callable) -> void:
	close_overlay()
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(300, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	label(title, 18, UiTheme.TEXT, v)
	label(text, 15, UiTheme.DIM, v)
	var h := hbox(v)
	button(
		"Yes",
		func() -> void:
			close_overlay()
			yes.call(),
		h
	)
	button("No", close_overlay, h)


func close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null


func has_overlay() -> bool:
	return _overlay != null


## Called for the Back key / gesture. Return true when handled.
func back() -> bool:
	if has_overlay():
		close_overlay()
		return true
	return false


static func item_text(id: String) -> String:
	var it := GameData.item(id)
	if it.is_empty():
		return "-"
	var parts := []
	for k in ["atk", "def", "hp", "ki", "spirit", "str", "agi", "spi"]:
		if int(it.get(k, 0)) != 0:
			parts.append("+%d %s" % [int(it[k]), k.to_upper()])
	return "%s  (%s)" % [it["name"], ", ".join(parts)]

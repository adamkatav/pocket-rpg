extends Screen
## Shows story text one paragraph at a time, then calls `done`.

var lines: Array = []
var done: Callable
var index := 0
var text_label: Label


func build() -> void:
	spacer()
	text_label = label("", 18, UiTheme.TEXT)
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spacer()
	button("Continue", _next)
	_show()


func _show() -> void:
	text_label.text = lines[index]


func _next() -> void:
	index += 1
	if index >= lines.size():
		done.call()
	else:
		_show()

class_name Figure
extends Control
## Placeholder art: a silhouette drawn from a shape name and a colour. Replaced by sprites later.

var shape := "tall"  # tall, wide, small, boss, hero, ally
var color := Color.GRAY
var facing := 1  # 1 = looks right, -1 = looks left
var selected := false


func _draw() -> void:
	var w := size.x
	var h := size.y
	var c := color
	match shape:
		"ally":
			draw_circle(Vector2(w / 2, h / 2), w * 0.34, Color(c, 0.25))
			draw_circle(Vector2(w / 2, h / 2), w * 0.22, c)
			draw_circle(Vector2(w / 2, h / 2), w * 0.1, Color.WHITE)
		_:
			var body_w := w * (0.75 if shape in ["wide", "boss"] else 0.5)
			var body_h := h * (0.45 if shape == "wide" else 0.6)
			var body := Rect2((w - body_w) / 2, h - body_h, body_w, body_h)
			draw_rect(body, c)
			var head_r := w * (0.2 if shape != "small" else 0.24)
			var head := Vector2(w / 2, body.position.y - head_r * 0.8)
			draw_circle(head, head_r, c.lightened(0.08))
			var eye_y := head.y - head_r * 0.1
			var eye_x := head_r * 0.35
			var eye := Color("e8d9b0") if shape != "hero" else Color("ffffff")
			draw_circle(Vector2(head.x - eye_x + facing * 3, eye_y), 2.2, eye)
			draw_circle(Vector2(head.x + eye_x + facing * 3, eye_y), 2.2, eye)
			if shape == "hero":
				draw_rect(
					Rect2(head.x - head_r, head.y - head_r * 0.6, head_r * 2, 4), UiTheme.ACCENT
				)
				draw_line(
					Vector2(head.x - facing * head_r, head.y - head_r * 0.4),
					Vector2(head.x - facing * (head_r + 10), head.y - head_r * 0.1),
					UiTheme.ACCENT,
					2
				)
			if shape == "boss":
				draw_rect(body.grow(-body.size.x * 0.35), c.darkened(0.4))
	if selected:
		draw_rect(Rect2(Vector2.ZERO, size).grow(3), Color(UiTheme.GOLD, 0.8), false, 2)

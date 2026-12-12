class_name HardwareView
extends Control
## Item passivo (Hardware) desenhado como um chip.

var hw_id := ""
var compact := false


func _init(id := "cache", c := false) -> void:
	hw_id = id
	compact = c
	custom_minimum_size = Vector2(196, 30) if compact else Vector2(210, 128)
	var h: Dictionary = Balance.HARDWARE[id]
	tooltip_text = "%s\n%s" % [L.t(h.name), L.t(h.desc)]


func _draw() -> void:
	var h: Dictionary = Balance.HARDWARE[hw_id]
	var col := Style.AMBER
	if compact:
		_chip(Vector2(12, size.y / 2), 16, col)
		draw_string(Style.font(), Vector2(28, size.y / 2 + 5), L.t(h.name), HORIZONTAL_ALIGNMENT_LEFT, size.x - 30, 12, Style.TEXT)
		return
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Style.PANEL)
	draw_rect(Rect2(0, 0, size.x, 22), Color(col, 0.14))
	draw_rect(r, Color(col, 0.7), false, 1.0)
	draw_string(Style.font_bold(), Vector2(8, 15), "HARDWARE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
	_chip(Vector2(30, 52), 30, col)
	draw_multiline_string(Style.font_bold(), Vector2(56, 46), L.t(h.name), HORIZONTAL_ALIGNMENT_LEFT, size.x - 62, 13, 2, Style.TEXT)
	draw_multiline_string(Style.font(), Vector2(10, 92), L.t(h.desc), HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 11, 3, Color(Style.TEXT, 0.7))


func _chip(c: Vector2, s: float, col: Color) -> void:
	var half := Vector2(s, s) / 2
	draw_rect(Rect2(c - half, Vector2(s, s)), Color(col, 0.12))
	draw_rect(Rect2(c - half, Vector2(s, s)), col, false, 1.5)
	draw_rect(Rect2(c - half * 0.4, half * 0.8), col)
	var pin := s * 0.18
	for k in 3:
		var t := -s * 0.3 + k * s * 0.3
		draw_line(c + Vector2(t, -s / 2), c + Vector2(t, -s / 2 - pin), col, 1.5)
		draw_line(c + Vector2(t, s / 2), c + Vector2(t, s / 2 + pin), col, 1.5)
		draw_line(c + Vector2(-s / 2, t), c + Vector2(-s / 2 - pin, t), col, 1.5)
		draw_line(c + Vector2(s / 2, t), c + Vector2(s / 2 + pin, t), col, 1.5)

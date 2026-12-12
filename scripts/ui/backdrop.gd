class_name Backdrop
extends Control
## Fundo animado: grade, faixa de varredura e glifos hexadecimais caindo.

const CHARS := "01ABCDEF#$<>/{}"

var t := 0.0
var glyphs: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in 50:
		glyphs.append({
			"p": Vector2(randf() * 1280, randf() * 720),
			"v": randf_range(6, 26),
			"c": CHARS[randi() % CHARS.length()],
			"a": randf_range(0.04, 0.16),
		})


func _process(d: float) -> void:
	t += d
	for g in glyphs:
		var p: Vector2 = g.p
		p.y += g.v * d
		if p.y > size.y + 20:
			p = Vector2(randf() * size.x, -20)
		g.p = p
		if randf() < 0.01:
			g.c = CHARS[randi() % CHARS.length()]
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Style.BG)
	var gc := Color(Style.LINE, 0.25)
	for x in range(0, int(size.x), 40):
		draw_line(Vector2(x, 0), Vector2(x, size.y), gc)
	for y in range(0, int(size.y), 40):
		draw_line(Vector2(0, y), Vector2(size.x, y), gc)
	var band := fmod(t * 50.0, size.y + 240) - 120
	draw_rect(Rect2(0, band, size.x, 100), Color(Style.GREEN, 0.02))
	var f := Style.font()
	for g in glyphs:
		draw_string(f, g.p, g.c, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Style.GREEN, g.a))

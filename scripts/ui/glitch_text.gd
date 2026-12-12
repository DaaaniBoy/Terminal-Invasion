class_name GlitchText
extends Control
## Texto grande com aberração cromática e "glitch" ocasional.

var text := ""
var font_size := 64
var color := Style.GREEN
var jitter := 0.0


func _init(tx := "", fs := 64, col := Style.GREEN) -> void:
	text = tx
	font_size = fs
	color = col
	custom_minimum_size = Vector2(0, fs * 1.15)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(_d: float) -> void:
	if randf() < 0.03:
		jitter = randf_range(2.0, 8.0)
	else:
		jitter = lerpf(jitter, 0.0, 0.15)
	queue_redraw()


func _draw() -> void:
	var f := Style.font_bold()
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x := (size.x - w) / 2
	var y := font_size * 0.95
	draw_string(f, Vector2(x - 2 - jitter, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(Style.MAGENTA, 0.55))
	draw_string(f, Vector2(x + 2 + jitter, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(Style.CYAN, 0.55))
	draw_string(f, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	if jitter > 3.0:
		var sy := randf() * size.y
		draw_rect(Rect2(x - 10, sy, w + 20, 4), Color(Style.BG, 0.9))

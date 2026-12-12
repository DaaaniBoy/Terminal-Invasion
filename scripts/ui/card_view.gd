class_name CardView
extends Control
## Carta de Script desenhada com formas geométricas (estilo terminal).

signal clicked(view: CardView)
signal dropped_on(src: CardView, dst: CardView)

const SIZE := Vector2(104, 148)

var card_id := ""
var zone := "hand"        # hand | queue | shop | preview
var index := -1
var extra_ram := 0        # taxa do boss "Criptografado"
var executing := false:
	set(v):
		executing = v
		queue_redraw()
var dim := false:
	set(v):
		dim = v
		queue_redraw()
var lift := 0.0:
	set(v):
		lift = v
		queue_redraw()

var _hover := false
var _press_pos := Vector2.ZERO


func _init(id := "ping", z := "hand") -> void:
	card_id = id
	zone = z
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = SIZE / 2
	mouse_filter = MOUSE_FILTER_STOP if z != "preview" else MOUSE_FILTER_IGNORE
	if z == "hand" or z == "queue":
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var c: Dictionary = Balance.SCRIPTS[id]
	tooltip_text = "[%s] %s  (RAM %d)\n%s" % [L.t(c.cls), L.t(c.name), c.ram, L.t(c.desc)]


func _ready() -> void:
	mouse_entered.connect(_on_enter)
	mouse_exited.connect(_on_exit)


func _on_enter() -> void:
	_hover = true
	if zone == "hand" or zone == "queue":
		create_tween().tween_property(self, "lift", 8.0, 0.08)
		Sfx.play("hover")
	queue_redraw()


func _on_exit() -> void:
	_hover = false
	create_tween().tween_property(self, "lift", 0.0, 0.1)
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press_pos = e.position
		elif e.position.distance_to(_press_pos) < 8.0:
			clicked.emit(self)


func _get_drag_data(at: Vector2) -> Variant:
	if zone != "queue":
		return null
	var holder := Control.new()
	var p := CardView.new(card_id, "preview")
	p.modulate.a = 0.85
	p.position = -at
	holder.add_child(p)
	set_drag_preview(holder)
	return self


func _can_drop_data(_at: Vector2, d: Variant) -> bool:
	return zone == "queue" and d is CardView and d.zone == "queue"


func _drop_data(_at: Vector2, d: Variant) -> void:
	dropped_on.emit(d, self)


func _draw() -> void:
	var c: Dictionary = Balance.SCRIPTS[card_id]
	var col := Style.class_color(c.cls)
	var f := Style.font()
	var fb := Style.font_bold()
	var o := Vector2(0, -lift)
	var r := Rect2(o, SIZE)

	if executing:
		draw_rect(r.grow(6), Color(col, 0.18))
		draw_rect(r.grow(3), Color(col, 0.35))
	draw_rect(r, Style.PANEL)
	draw_rect(Rect2(o, Vector2(SIZE.x, 22)), Color(col, 0.16))
	# linhas de "scan" internas
	for y in range(30, int(SIZE.y), 6):
		draw_line(o + Vector2(2, y), o + Vector2(SIZE.x - 2, y), Color(col, 0.035))
	var bw := 2.0 if (executing or _hover) else 1.0
	draw_rect(r, col if (executing or _hover) else Color(col, 0.65), false, bw)
	# cantos cortados decorativos
	draw_line(o + Vector2(SIZE.x - 10, SIZE.y), o + Vector2(SIZE.x, SIZE.y - 10), col, 1.0)
	draw_line(o + Vector2(0, 10), o + Vector2(10, 0), col, 1.0)

	draw_string(fb, o + Vector2(7, 15), Style.class_tag(c.cls), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
	# pips de RAM
	var total_ram: int = c.ram + extra_ram
	for k in total_ram:
		var pc := col if k < c.ram else Style.RED
		draw_rect(Rect2(o + Vector2(SIZE.x - 9 - k * 7, 7), Vector2(5, 9)), pc)

	draw_string(fb, o + Vector2(0, 42), L.t(c.name).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 14, Style.TEXT)
	_draw_icon(c, o + Vector2(SIZE.x / 2, 78), col)
	draw_multiline_string(f, o + Vector2(6, 116), L.t(c.desc), HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 12, 10, 3, Color(Style.TEXT, 0.7))

	if dim:
		draw_rect(r, Color(0, 0, 0, 0.55))


func _draw_icon(c: Dictionary, p: Vector2, col: Color) -> void:
	match c.cls:
		Balance.INJ:
			# seringa/seta de injeção + barras de dados
			draw_line(p + Vector2(0, -20), p + Vector2(0, 2), col, 3.0)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-10, 0), p + Vector2(10, 0), p + Vector2(0, 13)]), col)
			var bars := clampi(int(c.data / 100), 1, 6)
			var w := bars * 7 - 2
			for k in bars:
				draw_rect(Rect2(p + Vector2(-w / 2.0 + k * 7, 17), Vector2(5, 5)), Color(col, 0.8))
		Balance.OTI:
			var pts := PackedVector2Array()
			var inner := PackedVector2Array()
			for k in 7:
				var a := PI / 6 + k * TAU / 6
				pts.append(p + Vector2(cos(a), sin(a)) * 21)
				inner.append(p + Vector2(cos(a), sin(a)) * 14)
			draw_polyline(pts, col, 2.0)
			draw_polyline(inner, Color(col, 0.4), 1.0)
			draw_string(Style.font_bold(), p + Vector2(-20, 5), "x3", HORIZONTAL_ALIGNMENT_CENTER, 40, 14, col)
		Balance.OPE:
			draw_arc(p, 17, -PI * 0.35, PI * 1.35, 24, col, 2.5)
			var tip := p + Vector2(cos(-PI * 0.35), sin(-PI * 0.35)) * 17
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-2, -8), tip + Vector2(9, 1), tip + Vector2(-4, 6)]), col)
			draw_circle(p, 4, Color(col, 0.7))

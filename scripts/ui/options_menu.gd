class_name OptionsMenu
extends Control
## Menu de opções: idioma, modo de tela, resolução, filtro CRT e som.
## As mudanças valem na hora e ficam salvas (Settings).

signal closed
signal changed

var panel_box: VBoxContainer
var res_lbl: Label


## Botão de engrenagem desenhado (tela de título).
class GearButton extends Button:
	func _init() -> void:
		custom_minimum_size = Vector2(52, 52)
		focus_mode = FOCUS_NONE
		mouse_default_cursor_shape = CURSOR_POINTING_HAND
		flat = true
		pressed.connect(func(): Sfx.play("click"))
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var hot := is_hovered()
		var col := Style.CYAN if hot else Color(Style.CYAN, 0.75)
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(Style.CYAN, 0.16 if hot else 0.05))
		draw_rect(r, col, false, 1.0)
		var c := size / 2
		var pts := PackedVector2Array()
		var teeth := 8
		for k in teeth * 4:
			var a := TAU * k / (teeth * 4.0) + TAU / (teeth * 8.0)
			var outer := (k % 4) < 2
			pts.append(c + Vector2(cos(a), sin(a)) * (17.0 if outer else 12.5))
		draw_colored_polygon(pts, col)
		draw_circle(c, 5.5, Style.BG)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Style.PANEL, Style.CYAN, 2, 0, 26))
	p.custom_minimum_size.x = 640
	cc.add_child(p)
	panel_box = VBoxContainer.new()
	panel_box.add_theme_constant_override("separation", 14)
	p.add_child(panel_box)
	Settings.language_changed.connect(_build)
	_build()
	p.modulate.a = 0.0
	p.create_tween().tween_property(p, "modulate:a", 1.0, 0.2)


func _build() -> void:
	for c in panel_box.get_children():
		c.queue_free()
	panel_box.add_child(GlitchText.new(L.t("OPÇÕES"), 34, Style.CYAN))
	panel_box.add_child(HSeparator.new())

	var langs := []
	for code in L.LANGS:
		langs.append([L.LANGS[code], code])
	_choice_row(L.t("IDIOMA"), langs, Settings.language, func(v): Settings.set_language(v))
	_choice_row(L.t("MODO DE TELA"), [[L.t("JANELA"), false], [L.t("TELA CHEIA"), true]], Settings.fullscreen, func(v):
		Settings.set_fullscreen(v)
		_build())

	# Resolução: < 1600 x 900 >
	var hb := _row(L.t("RESOLUÇÃO"))
	var list := Settings.available_resolutions()
	var idx := maxi(0, list.find(Settings.resolution))
	var prev := Style.button("<", Style.CYAN, 48)
	var next := Style.button(">", Style.CYAN, 48)
	res_lbl = Style.label("%d x %d" % [list[idx].x, list[idx].y], 16, Style.TEXT, true)
	res_lbl.custom_minimum_size.x = 150
	res_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prev.pressed.connect(_step_res.bind(-1))
	next.pressed.connect(_step_res.bind(1))
	prev.disabled = Settings.fullscreen or idx <= 0
	next.disabled = Settings.fullscreen or idx >= list.size() - 1
	hb.add_child(prev)
	hb.add_child(res_lbl)
	hb.add_child(next)
	if Settings.fullscreen:
		res_lbl.text = L.t("tela inteira")
		res_lbl.add_theme_color_override("font_color", Style.DIM.lightened(0.3))

	_choice_row(L.t("FILTRO CRT"), [[L.t("LIGADO"), true], [L.t("DESLIGADO"), false]], Settings.crt, func(v): Settings.set_crt(v))
	_choice_row(L.t("SOM"), [[L.t("LIGADO"), false], [L.t("MUDO"), true]], Settings.muted, func(v): Settings.set_muted(v))

	var hint := Style.label(L.t("Atalhos: F11 tela cheia  ::  F2 filtro CRT  ::  M mudo"), 11, Style.DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_box.add_child(hint)
	panel_box.add_child(HSeparator.new())
	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	var back := Style.button(L.t("VOLTAR"), Style.GREEN, 220)
	back.set_meta("opt", "back")
	back.pressed.connect(close)
	bh.add_child(back)
	panel_box.add_child(bh)


func _row(title: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var l := Style.label(title, 14, Style.DIM.lightened(0.35), true)
	l.custom_minimum_size.x = 190
	hb.add_child(l)
	hb.add_child(Style.spacer())
	panel_box.add_child(hb)
	return hb


## Linha com opções exclusivas; options = [[texto, valor], ...]
func _choice_row(title: String, options: Array, current, apply: Callable) -> void:
	var hb := _row(title)
	for o in options:
		var b := Style.button(o[0], Style.CYAN, 150)
		b.toggle_mode = true
		b.button_pressed = (o[1] == current)
		b.set_meta("opt", str(o[1]))
		var value = o[1]
		b.pressed.connect(func():
			if value != current:
				apply.call(value)
				changed.emit()
			_build())
		hb.add_child(b)


func _step_res(d: int) -> void:
	var list := Settings.available_resolutions()
	var idx := clampi(maxi(0, list.find(Settings.resolution)) + d, 0, list.size() - 1)
	Settings.set_resolution(list[idx])
	changed.emit()
	_build()


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

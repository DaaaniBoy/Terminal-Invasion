class_name Overlay
extends RefCounted
## Painel modal centralizado (vitória, derrota, ajuda...).
## lines: Array de [texto_esq, texto_dir, Color] ou String (parágrafo).

static func open(parent: Control, title: String, color: Color, lines: Array, buttons: Array, btn_w := 200.0) -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Style.PANEL, color, 2, 0, 26))
	p.custom_minimum_size.x = 460
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	var tl := GlitchText.new(title, 34, color)
	vb.add_child(tl)
	vb.add_child(HSeparator.new())
	for line in lines:
		if line is String:
			var l := Style.label(line, 14, Style.TEXT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 600
			vb.add_child(l)
		else:
			var hb := HBoxContainer.new()
			var c: Color = line[2] if line.size() > 2 else Style.TEXT
			hb.add_child(Style.label(line[0], 16, Style.DIM.lightened(0.3)))
			hb.add_child(Style.spacer())
			hb.add_child(Style.label(line[1], 16, c, true))
			vb.add_child(hb)
	vb.add_child(HSeparator.new())
	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 12)
	vb.add_child(bh)
	for b in buttons:  # [texto, Callable, Color?]
		var btn := Style.button(b[0], b[2] if b.size() > 2 else color, btn_w)
		var cb: Callable = b[1]
		if cb.is_valid():
			btn.pressed.connect(cb)
		else:  # Callable() vazio = só fechar o painel
			btn.pressed.connect(dim.queue_free)
		bh.add_child(btn)
	p.modulate.a = 0.0
	p.pivot_offset = Vector2(230, 120)
	var tw := p.create_tween().set_parallel()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_property(p, "scale", Vector2.ONE, 0.25).from(Vector2(0.92, 0.92)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return dim

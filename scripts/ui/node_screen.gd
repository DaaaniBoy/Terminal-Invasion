class_name NodeScreen
extends Control
## Tela de um Nó: enfileire Scripts, respeite a RAM e derrube a Integridade do Firewall.

signal won
signal lost

var hand: Array = []
var queue: Array = []
var draw_pile: Array = []
var discard_pile: Array = []
var uploads_left := 0
var discards_left := 0
var target := 0
var total_score := 0
var shown_integrity := 0.0:
	set(v):
		shown_integrity = v
		if integ_bar:
			integ_bar.queue_redraw()
			integ_lbl.text = "%s / %s" % [Style.fmt(ceilf(v)), Style.fmt(target)]
var busy := false
var _pending_tr := false
var log_entries: Array = []  # [texto (pt), args, cor] para retraduzir

var root: MarginContainer
var fx_layer: Control
var hand_box: HBoxContainer
var queue_box: HBoxContainer
var queue_hint: Label
var hand_title: Label
var data_lbl: Label
var clock_lbl: Label
var score_lbl: Label
var preview_lbl: Label
var integ_bar: Control
var integ_lbl: Label
var ram_lbl: Label
var ram_meter: Control
var uploads_meter: Control
var uploads_lbl: Label
var discards_lbl: Label
var tokens_lbl: Label
var deck_lbl: Label
var hw_title: Label
var hw_list: VBoxContainer
var log_box: RichTextLabel
var upload_btn: Button
var discard_btn: Button
var sort_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build()
	_start_node()


# ------------------------------------------------------------------ UI

func _build() -> void:
	root = MarginContainer.new()
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		root.add_theme_constant_override("margin_" + side, 14)
	add_child(root)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	root.add_child(vb)
	vb.add_child(_build_top())
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	hb.add_child(_build_side())
	hb.add_child(_build_center())
	fx_layer = Control.new()
	fx_layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fx_layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(fx_layer)


func _build_top() -> Control:
	var p := PanelContainer.new()
	var boss := Game.is_boss()
	if boss:
		p.add_theme_stylebox_override("panel", Style.box(Color(Style.PANEL, 0.92), Color(Style.RED, 0.6), 1, 0, 12))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	p.add_child(hb)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 0)
	left.custom_minimum_size.x = 210
	left.add_child(Style.label(L.f("NÓ %02d/%02d", [Game.phase + 1, Balance.TARGETS.size()]), 26, Style.RED if boss else Style.GREEN, true))
	left.add_child(Style.label(("[BOSS] " if boss else "") + "FIREWALL // " + Game.firewall_name(), 12, Style.DIM.lightened(0.2)))
	hb.add_child(left)

	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.add_child(Style.label(L.t("INTEGRIDADE DO FIREWALL"), 12, Style.DIM.lightened(0.2)))
	row.add_child(Style.spacer())
	integ_lbl = Style.label("", 14, Style.RED, true)
	row.add_child(integ_lbl)
	mid.add_child(row)
	integ_bar = Control.new()
	integ_bar.custom_minimum_size.y = 18
	integ_bar.draw.connect(_draw_integrity)
	mid.add_child(integ_bar)
	hb.add_child(mid)

	if boss:
		var b := Game.boss()
		var bp := PanelContainer.new()
		bp.add_theme_stylebox_override("panel", Style.box(Color(Style.RED, 0.08), Style.RED, 1, 0, 8))
		bp.custom_minimum_size.x = 330
		var bv := VBoxContainer.new()
		bv.add_theme_constant_override("separation", 2)
		bv.add_child(Style.label(L.t("!! ANTIVÍRUS: ") + L.t(b.name).to_upper(), 13, Style.RED, true))
		var d := Style.label(L.t(b.desc), 12, Style.TEXT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bv.add_child(d)
		bp.add_child(bv)
		hb.add_child(bp)
	return p


func _section(text: String, color := Style.DIM) -> Label:
	return Style.label("// " + L.t(text), 12, color.lightened(0.15), true)


func _row(parent: Control, name: String, size := 14, color := Style.TEXT) -> Label:
	var hb := HBoxContainer.new()
	hb.add_child(Style.label(L.t(name), 13, Style.DIM.lightened(0.3)))
	hb.add_child(Style.spacer())
	var v := Style.label("", size, color, true)
	hb.add_child(v)
	parent.add_child(hb)
	return v


func _build_side() -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 232
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	p.add_child(vb)
	vb.add_child(_section("STATUS"))
	tokens_lbl = _row(vb, "TOKENS", 18, Style.AMBER)
	uploads_lbl = _row(vb, "UPLOADS", 14, Style.GREEN)
	uploads_meter = Control.new()
	uploads_meter.custom_minimum_size.y = 12
	uploads_meter.draw.connect(_draw_uploads)
	vb.add_child(uploads_meter)
	discards_lbl = _row(vb, "DESCARTES", 14, Style.MAGENTA)
	deck_lbl = _row(vb, "DECK / DESC.", 13)
	vb.add_child(HSeparator.new())
	hw_title = _section("HARDWARE", Style.AMBER)
	vb.add_child(hw_title)
	hw_list = VBoxContainer.new()
	hw_list.add_theme_constant_override("separation", 2)
	vb.add_child(hw_list)
	vb.add_child(HSeparator.new())
	vb.add_child(_section("LOG"))
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	log_box.size_flags_vertical = SIZE_EXPAND_FILL
	log_box.custom_minimum_size.y = 80
	vb.add_child(log_box)
	return p


func _build_center() -> Control:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)

	# Fila de execução
	var qp := PanelContainer.new()
	qp.add_theme_stylebox_override("panel", Style.box(Color(Style.PANEL, 0.92), Color(Style.GREEN, 0.45), 1, 0, 10))
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 8)
	qp.add_child(qv)
	var qh := HBoxContainer.new()
	qh.add_theme_constant_override("separation", 10)
	qh.add_child(Style.label(L.t("> FILA_DE_EXECUÇÃO"), 14, Style.GREEN, true))
	qh.add_child(Style.label(L.t("[ esquerda -> direita | arraste p/ reordenar ]"), 11, Style.DIM))
	qh.add_child(Style.spacer())
	ram_lbl = Style.label("", 14, Style.GREEN, true)
	qh.add_child(ram_lbl)
	ram_meter = Control.new()
	ram_meter.custom_minimum_size = Vector2(170, 14)
	ram_meter.size_flags_vertical = SIZE_SHRINK_CENTER
	ram_meter.draw.connect(_draw_ram)
	qh.add_child(ram_meter)
	qv.add_child(qh)
	var qc := CenterContainer.new()
	qc.custom_minimum_size.y = CardView.SIZE.y + 6
	queue_box = HBoxContainer.new()
	queue_box.add_theme_constant_override("separation", 6)
	qc.add_child(queue_box)
	queue_hint = Style.label(L.t("clique nos scripts da mão para enfileirá-los"), 13, Style.DIM)
	qc.add_child(queue_hint)
	qv.add_child(qc)
	vb.add_child(qp)

	# Placar Dados x Clock
	var sp := HBoxContainer.new()
	sp.alignment = BoxContainer.ALIGNMENT_CENTER
	sp.add_theme_constant_override("separation", 18)
	data_lbl = _score_box(sp, "DADOS", Style.GREEN)
	sp.add_child(Style.label("×", 30, Style.DIM.lightened(0.3), true))
	clock_lbl = _score_box(sp, "CLOCK RATE", Style.CYAN)
	sp.add_child(Style.label("=", 30, Style.DIM.lightened(0.3), true))
	score_lbl = _score_box(sp, "PONTUAÇÃO", Style.AMBER)
	preview_lbl = Style.label("", 11, Style.DIM)
	preview_lbl.custom_minimum_size.x = 120
	sp.add_child(preview_lbl)
	vb.add_child(sp)

	# Mão
	var hp := VBoxContainer.new()
	hp.size_flags_vertical = SIZE_EXPAND_FILL
	hp.add_theme_constant_override("separation", 10)
	hand_title = Style.label("", 13, Style.DIM.lightened(0.3), true)
	hp.add_child(hand_title)
	var hc := CenterContainer.new()
	hc.size_flags_vertical = SIZE_EXPAND_FILL
	hand_box = HBoxContainer.new()
	hand_box.add_theme_constant_override("separation", 6)
	hc.add_child(hand_box)
	hp.add_child(hc)
	vb.add_child(hp)

	# Botões
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 12)
	sort_btn = Style.button(L.t("ORDENAR MÃO"), Style.CYAN)
	sort_btn.pressed.connect(_sort_hand)
	bh.add_child(sort_btn)
	bh.add_child(Style.spacer())
	discard_btn = Style.button(L.t("DESCARTAR"), Style.MAGENTA, 190)
	discard_btn.pressed.connect(_do_discard)
	bh.add_child(discard_btn)
	upload_btn = Style.button("UPLOAD >>", Style.GREEN, 230)
	upload_btn.custom_minimum_size.y = 46
	upload_btn.add_theme_font_size_override("font_size", 20)
	upload_btn.pressed.connect(_do_upload)
	bh.add_child(upload_btn)
	vb.add_child(bh)
	return vb


func _score_box(parent: Control, title: String, color: Color) -> Label:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.box(Color(color, 0.05), Color(color, 0.5), 1, 0, 6))
	p.custom_minimum_size.x = 170
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	var t := Style.label(L.t(title), 10, Color(color, 0.7), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var l := Style.label("0", 28, color, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	p.add_child(v)
	parent.add_child(p)
	return l


func _draw_integrity() -> void:
	var r := Rect2(Vector2.ZERO, integ_bar.size)
	integ_bar.draw_rect(r, Style.PANEL2)
	var ratio := clampf(shown_integrity / maxf(1.0, target), 0.0, 1.0)
	var fill := Rect2(Vector2.ZERO, Vector2(r.size.x * ratio, r.size.y))
	integ_bar.draw_rect(fill, Color(Style.RED, 0.75))
	for i in range(1, 20):
		var x := r.size.x * i / 20.0
		integ_bar.draw_line(Vector2(x, 0), Vector2(x, r.size.y), Color(Style.BG, 0.8), 2.0)
	integ_bar.draw_rect(r, Color(Style.RED, 0.6), false, 1.0)


func _draw_uploads() -> void:
	var m := Game.max_uploads()
	for i in m:
		var c := Vector2(6 + i * 18, 6)
		if i < uploads_left:
			uploads_meter.draw_circle(c, 5, Style.GREEN)
		else:
			uploads_meter.draw_arc(c, 5, 0, TAU, 16, Style.DIM, 1.0)


func _draw_ram() -> void:
	var m := Game.max_ram()
	var used := Game.seq_ram(queue)
	var n := maxi(m, used)
	var w := minf(14.0, (ram_meter.size.x - 2) / n)
	for i in n:
		var r := Rect2(ram_meter.size.x - n * w + i * w, 0, w - 3, ram_meter.size.y)
		if i < used:
			ram_meter.draw_rect(r, Style.RED if i >= m else Style.GREEN)
		else:
			ram_meter.draw_rect(r, Style.DIM, false, 1.0)


# ------------------------------------------------------------------ Lógica

func _start_node() -> void:
	target = Game.target()
	uploads_left = Game.max_uploads()
	discards_left = Game.max_discards()
	draw_pile = Game.deck.duplicate()
	Game.shuffle(draw_pile)
	shown_integrity = target
	_log("conectando a %s...", [Game.firewall_name()], "4f7f70")
	_log("integridade alvo: %s", [target], "ff4455")
	if Game.is_boss():
		_log("!! antivírus detectado: %s", [Game.boss().name], "ff4455")
	_draw_to_full()
	_rebuild_cards()
	_refresh()


func _draw_to_full() -> void:
	while hand.size() + queue.size() < Game.hand_size():
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				break
			draw_pile = discard_pile
			discard_pile = []
			Game.shuffle(draw_pile)
			_log("reciclando scripts descartados", [], "33e1ff")
		hand.append(draw_pile.pop_back())


func _rebuild_cards() -> void:
	for c in hand_box.get_children():
		c.queue_free()
	for c in queue_box.get_children():
		c.queue_free()
	for i in hand.size():
		var v := CardView.new(hand[i], "hand")
		v.index = i
		v.clicked.connect(_on_hand_clicked)
		hand_box.add_child(v)
	for i in queue.size():
		var v := CardView.new(queue[i], "queue")
		v.index = i
		if i == 0:
			v.extra_ram = Game.first_card_tax()
		v.clicked.connect(_on_queue_clicked)
		v.dropped_on.connect(_on_dropped)
		queue_box.add_child(v)
	queue_hint.visible = queue.is_empty()


func _refresh() -> void:
	if _pending_tr and not busy:
		retranslate()
		return
	var res := Scorer.run(queue, Game.hardware, Game.clock_cap())
	var used := Game.seq_ram(queue)
	var m := Game.max_ram()
	if not busy:
		data_lbl.text = Style.fmt(res.data)
		clock_lbl.text = Style.clk(res.clock)
		score_lbl.text = Style.fmt(res.score)
		if used > m:
			preview_lbl.text = L.t("RAM EXCEDIDA")
			preview_lbl.add_theme_color_override("font_color", Style.RED)
		else:
			preview_lbl.text = L.t("[previsão]") if not queue.is_empty() else ""
			preview_lbl.add_theme_color_override("font_color", Style.DIM)
	ram_lbl.text = "RAM %d/%d" % [used, m]
	ram_lbl.add_theme_color_override("font_color", Style.RED if used > m else Style.GREEN)
	ram_meter.queue_redraw()
	uploads_meter.queue_redraw()
	tokens_lbl.text = "TK %d" % Game.tokens
	uploads_lbl.text = "%d/%d" % [uploads_left, Game.max_uploads()]
	discards_lbl.text = "%d/%d" % [discards_left, Game.max_discards()]
	deck_lbl.text = "%d / %d" % [draw_pile.size(), discard_pile.size()]
	hand_title.text = L.f("> MÃO [%d/%d]   RAM máx. %d", [hand.size(), Game.hand_size(), m])
	hw_title.text = "// HARDWARE [%d/%d]" % [Game.hardware.size(), Balance.MAX_HARDWARE]
	if hw_list.get_child_count() != Game.hardware.size():
		for c in hw_list.get_children():
			c.queue_free()
		for id in Game.hardware:
			hw_list.add_child(HardwareView.new(id, true))
		if Game.hardware.is_empty():
			hw_list.add_child(Style.label(L.t("nenhum"), 12, Style.DIM))
	upload_btn.disabled = busy or queue.is_empty() or used > m
	discard_btn.disabled = busy or discards_left <= 0 or queue.is_empty() or queue.size() > Balance.MAX_DISCARD_CARDS
	discard_btn.text = L.f("DESCARTAR [%d]", discards_left)
	sort_btn.disabled = busy


func _on_hand_clicked(v: CardView) -> void:
	if busy:
		return
	if queue.size() >= Balance.MAX_QUEUE:
		Sfx.play("deny")
		return
	hand.remove_at(v.index)
	queue.append(v.card_id)
	Sfx.play("card")
	_rebuild_cards()
	_refresh()


func _on_queue_clicked(v: CardView) -> void:
	if busy:
		return
	queue.remove_at(v.index)
	hand.append(v.card_id)
	Sfx.play("uncard")
	_rebuild_cards()
	_refresh()


func _on_dropped(src: CardView, dst: CardView) -> void:
	if busy or src == dst:
		return
	var id: String = queue[src.index]
	queue.remove_at(src.index)
	queue.insert(dst.index, id)
	Sfx.play("card", 1.2)
	_rebuild_cards()
	_refresh()


func _sort_hand() -> void:
	hand.sort_custom(func(a, b):
		var ca: Dictionary = Balance.SCRIPTS[a]
		var cb: Dictionary = Balance.SCRIPTS[b]
		if ca.cls != cb.cls:
			return Balance.CLASS_ORDER[ca.cls] < Balance.CLASS_ORDER[cb.cls]
		return ca.ram < cb.ram)
	_rebuild_cards()
	_refresh()


func _do_discard() -> void:
	if busy or discard_btn.disabled:
		return
	discards_left -= 1
	_log("descartados %d scripts", [queue.size()], "ff3fa4")
	discard_pile.append_array(queue)
	queue.clear()
	Sfx.play("discard")
	_draw_to_full()
	_rebuild_cards()
	_refresh()


func _do_upload() -> void:
	if busy or upload_btn.disabled:
		return
	busy = true
	_refresh()
	var res := Scorer.run(queue, Game.hardware, Game.clock_cap())
	Sfx.play("upload")
	_log("> upload: %d scripts", [queue.size()], "39ff88")
	data_lbl.text = "0"
	clock_lbl.text = Style.clk(Balance.BASE_CLOCK)
	score_lbl.text = "..."
	preview_lbl.text = L.t("[executando]")
	await get_tree().create_timer(0.3, false).timeout

	var views := queue_box.get_children()
	var steps: Array = res.steps
	var delay := clampf(3.0 / maxf(1.0, steps.size()), 0.1, 0.38)
	var combo := 0
	for s in steps:
		var v: CardView = views[s.index]
		v.executing = true
		var tw := v.create_tween()
		tw.tween_property(v, "scale", Vector2(1.1, 1.1), delay * 0.3)
		tw.tween_property(v, "scale", Vector2.ONE, delay * 0.4)
		var at := v.global_position + Vector2(v.size.x / 2, -14)
		if not s.ok:
			_float_text(L.t(s.text), at, Style.RED, 18)
			Sfx.play("fail")
		else:
			combo += 1
			match s.kind:
				"data":
					_float_text(s.text, at, Style.GREEN, 22)
					Sfx.play("data", 1.0 + minf(combo * 0.05, 1.0))
					_bump(data_lbl)
				"clock":
					_float_text(s.text, at, Style.CYAN, 26)
					Sfx.play("clock")
					_bump(clock_lbl)
				"react":
					_float_text("<<", at, Style.MAGENTA, 22)
					Sfx.play("react")
		data_lbl.text = Style.fmt(s.data)
		clock_lbl.text = Style.clk(s.clock)
		await get_tree().create_timer(delay, false).timeout
		v.executing = false

	var gained: int = res.score
	score_lbl.text = Style.fmt(gained)
	_bump(score_lbl, 1.3)
	total_score = Scorer.add_safe(total_score, gained)
	Game.total_data = Scorer.add_safe(Game.total_data, gained)
	Game.best_upload = maxi(Game.best_upload, gained)
	_log("%s dados transmitidos", [gained], "ffb000")
	var center := integ_bar.global_position + integ_bar.size / 2
	_float_text("-" + Style.fmt(gained), center + Vector2(0, 20), Style.AMBER, 30)
	Sfx.play("hit")
	_shake(7.0)
	var tw2 := create_tween()
	tw2.tween_property(self, "shown_integrity", float(maxi(0, target - total_score)), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw2.finished
	await get_tree().create_timer(0.25, false).timeout

	discard_pile.append_array(queue)
	queue.clear()
	uploads_left -= 1
	if total_score >= target:
		_win()
		return
	if uploads_left <= 0:
		_lose()
		return
	_draw_to_full()
	busy = false
	_rebuild_cards()
	_refresh()


func _win() -> void:
	Sfx.play("win")
	_log("FIREWALL QUEBRADO", [], "39ff88")
	_rebuild_cards()
	_refresh()
	Game.node_log.append({"score": total_score, "uploads": Game.max_uploads() - uploads_left})
	var r := Game.compute_reward(uploads_left)
	var last := Game.phase >= Balance.TARGETS.size() - 1
	Overlay.open(self, L.t("FIREWALL QUEBRADO"), Style.GREEN, [
		[L.t("Integridade derrubada"), Style.fmt(total_score) + " / " + Style.fmt(target), Style.TEXT],
		[L.t("Vitória base"), "+%d TK" % r.base, Style.AMBER],
		[L.f("Eficiência (%d uploads restantes)", uploads_left), "+%d TK" % r.eff, Style.AMBER],
		[L.f("Juros (TK %d guardados)", Game.tokens), "+%d TK" % r.interest, Style.AMBER],
		["TOTAL", "+%d TK" % r.total, Style.GREEN],
	], [[L.t("FINALIZAR INVASÃO") if last else L.t("ACESSAR DARK WEB >>"), func():
		Game.tokens += r.total
		won.emit()]])


func _lose() -> void:
	Sfx.play("fail")
	_log("CONEXÃO RASTREADA", [], "ff4455")
	Game.failed_node = {"score": total_score, "uploads": Game.max_uploads()}
	_rebuild_cards()
	_refresh()
	# Transição: alarme vermelho piscando + tremor, depois a tela de derrota
	var flash := ColorRect.new()
	flash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	flash.color = Color(Style.RED, 0.0)  # bloqueia cliques durante a transição
	add_child(flash)
	var banner := Style.label(L.t("!! TRACE COMPLETO :: CONEXÃO RASTREADA !!"), 34, Style.RED, true)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.add_theme_stylebox_override("normal", Style.box(Color(Style.BG, 0.94), Style.RED, 2, 0, 18))
	banner.set_anchors_and_offsets_preset(PRESET_HCENTER_WIDE)
	banner.offset_top = -50
	banner.offset_bottom = 50
	banner.pivot_offset = Vector2(get_viewport_rect().size.x / 2, 50)
	add_child(banner)
	banner.create_tween().tween_property(banner, "scale:y", 1.0, 0.18).from(0.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_shake(12.0)
	var tw := create_tween()
	for k in 3:
		tw.tween_callback(Sfx.play.bind("deny", 0.8))
		tw.tween_property(flash, "color:a", 0.4, 0.07)
		tw.tween_property(flash, "color:a", 0.05, 0.25)
	tw.tween_property(flash, "color", Color(0, 0, 0, 1), 0.35)
	await tw.finished
	lost.emit()


# ------------------------------------------------------------------ FX

## Log lateral. args numéricos são formatados com Style.fmt; nomes de boss são traduzidos.
func _log(t: String, args: Array = [], color := "39ff88", store := true) -> void:
	if store:
		log_entries.append([t, args, color])
	var a := []
	for x in args:
		a.append(Style.fmt(x) if (x is int or x is float) and t.contains("%s") else (L.t(x) if x is String and I18n.EN.has(x) else x))
	log_box.append_text("[color=#%s]%s[/color]\n" % [color, L.t(t) % a if not a.is_empty() else L.t(t)])


## Reconstrói a interface no idioma atual, mantendo o estado do nó.
## Durante a animação de upload a troca fica para depois (as cartas estão em uso).
func retranslate() -> void:
	if busy:
		_pending_tr = true
		return
	_pending_tr = false
	root.queue_free()
	fx_layer.queue_free()
	_build()
	shown_integrity = shown_integrity
	for e in log_entries:
		_log(e[0], e[1], e[2], false)
	_rebuild_cards()
	_refresh()


func _float_text(text: String, at: Vector2, color: Color, fsize := 22) -> void:
	var l := Style.label(text, fsize, color, true)
	fx_layer.add_child(l)
	l.position = at - fx_layer.global_position - Vector2(l.get_minimum_size().x / 2, l.get_minimum_size().y / 2)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 48, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.35)
	tw.chain().tween_callback(l.queue_free)


func _bump(l: Label, amount := 1.2) -> void:
	l.pivot_offset = l.size / 2
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2(amount, amount), 0.06)
	tw.tween_property(l, "scale", Vector2.ONE, 0.12)


func _shake(strength := 6.0) -> void:
	var tw := create_tween()
	for i in 6:
		tw.tween_property(root, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength, 0.03)
	tw.tween_property(root, "position", Vector2.ZERO, 0.04)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE, KEY_ENTER:
				_do_upload()
			KEY_D:
				_do_discard()
			KEY_S:
				if not busy:
					_sort_hand()


## Usado nos testes automáticos: enfileira scripts que caibam na RAM.
func debug_fill() -> void:
	var i := 0
	while i < hand.size():
		var trial := queue.duplicate()
		trial.append(hand[i])
		if Game.seq_ram(trial) <= Game.max_ram():
			queue.append(hand[i])
			hand.remove_at(i)
		else:
			i += 1
	_rebuild_cards()
	_refresh()

class_name EndScreen
extends Control
## Tela de fim de run (vitória ou derrota): terminal, lista de firewalls animada,
## relatório contando, carimbo de classificação/perfil e deck final.
## Clique ou tecla pula a animação.

signal back
signal new_run

const RANKS := [
	[0, "OPERADOR", Style.GREEN],
	[100000, "HACKER DE ELITE", Style.CYAN],
	[300000, "FANTASMA NA REDE", Style.MAGENTA],
	[1000000, "LENDA DO SUBSOLO", Style.AMBER],
]

# Perfil na derrota, pelo nó alcançado (1-based)
const PROFILES := [
	[1, "SCRIPT KIDDIE", Style.DIM],
	[4, "INTRUSO", Style.GREEN],
	[7, "AMEAÇA PERSISTENTE", Style.CYAN],
	[10, "QUASE LENDA", Style.MAGENTA],
]

## Dicas da derrota: [texto (pt), argumentos]
static func tips() -> Array:
	return [
		["Repetidor só multiplica se os vizinhos da esquerda e da direita forem da mesma classe.", []],
		["Reativação logo depois de um Repetidor válido multiplica o Clock de novo.", []],
		["Uploads não usados valem +%d Tokens cada: vencer rápido acelera a economia.", [Balance.EFFICIENCY_PER_UPLOAD]],
		["Guarde Tokens: a cada %d guardados você ganha +1 de juros (máx. +%d).", [Balance.INTEREST_STEP, Balance.INTEREST_CAP]],
		["Memória RAM (+3) abre espaço para combos de Repetidor + Reativação.", []],
		["Use DESCARTAR para cavar o deck atrás das peças do seu combo.", []],
		["Expertise dobra cada ativação da classe: combina muito bem com Reativação.", []],
		["Contra a Trava de Clock (x%d), aposte em Dados: Injetores e Reativação.", [int(Balance.CLOCK_LOCK_CAP)]],
	]

var defeat := false
var accent := Style.GREEN
var master: Tween
var skipped := false
var root_box: MarginContainer
var flash: ColorRect
var term: Label
var title: GlitchText
var subtitle: Label
var rows: Array = []
var stat_labels: Array = []   # [Label, valor, formatador]
var rank_panel: PanelContainer
var deck_panel: PanelContainer
var deck_box: HBoxContainer
var hw_box: GridContainer
var buttons: HBoxContainer
var hint: Label
var tip: Array


class FirewallRow extends Control:
	## mode: "broken" (riscado), "caught" (te rastreou), "out" (não alcançado)
	var idx := 0
	var mode := "broken"
	var progress := 0.0:
		set(v):
			progress = v
			queue_redraw()

	func _init(i: int, m: String) -> void:
		idx = i
		mode = m
		custom_minimum_size.y = 40

	func _draw() -> void:
		var f := Style.font()
		var fb := Style.font_bold()
		var boss: bool = Balance.BOSSES.has(idx)
		var y := 25.0
		var target: int = Balance.TARGETS[idx]
		var fw_name: String = Balance.FIREWALLS[idx] + (" [BOSS]" if boss else "")
		var right := size.x - 96
		match mode:
			"broken":
				var done := progress >= 1.0
				var name_col := Style.RED if boss else Style.TEXT
				if done:
					name_col = Color(name_col, 0.45)
				var score := target
				if idx < Game.node_log.size():
					score = int(Game.node_log[idx].score)
				draw_string(f, Vector2(0, y), "%02d" % (idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Style.DIM)
				draw_string(f, Vector2(30, y), fw_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, name_col)
				draw_string(f, Vector2(0, y), Style.fmt(score), HORIZONTAL_ALIGNMENT_RIGHT, right, 14, Color(Style.AMBER, 0.85 if done else 0.3))
				draw_string(fb, Vector2(0, y), L.t("[QUEBRADO]") if done else L.t("[ATIVO]"), HORIZONTAL_ALIGNMENT_RIGHT, size.x, 12, Style.GREEN if done else Color(Style.RED, 0.5))
				if progress > 0.0:
					var w := (right - 26) * minf(progress, 1.0)
					draw_line(Vector2(26, y - 5), Vector2(26 + w, y - 5), Color(Style.GREEN, 0.75), 1.5)
			"caught":
				var lit := progress > 0.0
				draw_rect(Rect2(-6, 2, size.x + 12, size.y - 4), Color(Style.RED, 0.14 if lit else 0.04))
				if lit:
					draw_rect(Rect2(-6, 2, size.x + 12, size.y - 4), Color(Style.RED, 0.8), false, 1.0)
				draw_string(fb, Vector2(0, y - 6), "%02d" % (idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Style.RED)
				draw_string(fb, Vector2(30, y - 6), fw_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Style.RED)
				draw_string(fb, Vector2(0, y - 6), L.t("[RASTREOU VOCÊ]"), HORIZONTAL_ALIGNMENT_RIGHT, size.x, 12, Style.RED if lit else Color(Style.RED, 0.4))
				# barra: quanto da integridade você derrubou
				var frac := clampf(float(Game.failed_node.get("score", 0)) / target, 0.0, 1.0)
				var bar := Rect2(30, y + 2, right - 30, 6)
				draw_rect(bar, Style.PANEL2)
				draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac * progress, bar.size.y)), Style.AMBER)
				draw_rect(bar, Color(Style.RED, 0.5), false, 1.0)
				draw_string(f, Vector2(right + 6, y + 9), "%d%%" % int(round(frac * 100 * progress)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Style.AMBER)
			"out":
				var c := Color(Style.DIM, 0.35 + 0.35 * progress)
				draw_string(f, Vector2(0, y), "%02d" % (idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)
				draw_string(f, Vector2(30, y), fw_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)
				draw_string(f, Vector2(0, y), Style.fmt(target), HORIZONTAL_ALIGNMENT_RIGHT, right, 14, c)
				draw_string(fb, Vector2(0, y), "[--------]", HORIZONTAL_ALIGNMENT_RIGHT, size.x, 12, c)


func _init(is_defeat := false) -> void:
	defeat = is_defeat
	accent = Style.RED if defeat else Style.GREEN
	var all := tips()
	tip = all[randi() % all.size()]


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build()
	_animate()


# ------------------------------------------------------------------ UI

func _build() -> void:
	root_box = MarginContainer.new()
	root_box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left", "right"]:
		root_box.add_theme_constant_override("margin_" + side, 30)
	for side in ["top", "bottom"]:
		root_box.add_theme_constant_override("margin_" + side, 18)
	add_child(root_box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	root_box.add_child(vb)

	var fw: String = Balance.FIREWALLS[mini(Game.phase, Balance.FIREWALLS.size() - 1)]
	if defeat:
		term = Style.label(L.f("> trace concluído :: origem localizada em %s\n> conexão encerrada pelo host %s", [_fake_ip(), fw]), 13, Style.RED)
	else:
		term = Style.label(L.f("root@%s:~# whoami\nroot  ::  privilégios totais concedidos", _corp()), 13, Style.GREEN)
	term.visible_ratio = 0.0
	vb.add_child(term)
	title = GlitchText.new(L.t("RASTREADO") if defeat else L.t("ACESSO ROOT"), 64, accent)
	title.modulate.a = 0.0
	vb.add_child(title)
	var sub_text := L.t("Todos os 10 firewalls caíram. A rede corporativa é sua.")
	if defeat:
		var target := Game.target()
		var got: int = Game.failed_node.get("score", 0)
		sub_text = L.f("Faltaram %s dados (%d%% da integridade) para derrubar %s.", [
			Style.fmt(maxi(0, target - got)), int(round(100.0 * maxi(0, target - got) / target)), fw])
	subtitle = Style.label(sub_text, 15, Style.TEXT)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.modulate.a = 0.0
	vb.add_child(subtitle)

	var body := HBoxContainer.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	vb.add_child(body)

	# Firewalls
	var fp := PanelContainer.new()
	fp.add_theme_stylebox_override("panel", Style.box(Color(Style.PANEL, 0.92), Color(accent, 0.4), 1, 0, 12))
	fp.custom_minimum_size.x = 470
	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 2)
	fp.add_child(fv)
	fv.add_child(Style.label(L.t("// PROGRESSO DA INVASÃO") if defeat else L.t("// FIREWALLS DERRUBADOS"), 12, accent, true))
	fv.add_child(HSeparator.new())
	for i in Balance.TARGETS.size():
		var mode := "broken"
		if defeat and i == Game.phase:
			mode = "caught"
		elif defeat and i > Game.phase:
			mode = "out"
		var r := FirewallRow.new(i, mode)
		rows.append(r)
		fv.add_child(r)
	body.add_child(fp)

	# Coluna direita
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	right.add_child(top)
	var sp := PanelContainer.new()
	sp.size_flags_horizontal = SIZE_EXPAND_FILL
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 3)
	sp.add_child(sv)
	sv.add_child(Style.label(L.t("// RELATÓRIO DA INVASÃO"), 12, Style.DIM.lightened(0.3), true))
	var total := Balance.TARGETS.size()
	if defeat:
		_stat(sv, "Nó alcançado", Game.phase + 1, Style.RED, func(v): return "%02d/%02d" % [int(v), total])
		_stat(sv, "Firewalls derrubados", Game.node_log.size(), Style.GREEN, func(v): return str(int(v)))
	_stat(sv, "Dados transmitidos", Game.total_data, Style.GREEN, Style.fmt)
	_stat(sv, "Melhor upload", Game.best_upload, Style.AMBER, Style.fmt)
	if not defeat:
		_stat(sv, "Uploads usados", Game.uploads_used(), Style.TEXT, func(v): return str(int(v)))
		_stat(sv, "Tokens restantes", Game.tokens, Style.AMBER, func(v): return "TK %d" % int(v))
	_stat(sv, "Tempo de run", Game.run_seconds(), Style.CYAN, func(v): return "%02d:%02d" % [int(v) / 60, int(v) % 60])
	top.add_child(sp)

	var rk := _profile() if defeat else _rank()
	rank_panel = PanelContainer.new()
	rank_panel.add_theme_stylebox_override("panel", Style.box(Color(rk[2], 0.08), rk[2], 2, 0, 12))
	rank_panel.custom_minimum_size = Vector2(250, 0)
	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	var rt := Style.label(L.t("PERFIL DO INVASOR") if defeat else L.t("CLASSIFICAÇÃO"), 12, Color(rk[2], 0.8), true)
	rt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(rt)
	var rl := Style.label(L.t(rk[1]), 24, rk[2], true)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(rl)
	var rs := Style.label(L.t("baseado no nó alcançado") if defeat else L.t("baseada no melhor upload"), 10, Style.DIM.lightened(0.2))
	rs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(rs)
	rank_panel.add_child(rv)
	rank_panel.modulate.a = 0.0
	top.add_child(rank_panel)

	deck_panel = PanelContainer.new()
	deck_panel.size_flags_vertical = SIZE_EXPAND_FILL
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	deck_panel.add_child(dv)
	dv.add_child(Style.label(L.f("// DECK FINAL [%d scripts]", Game.deck.size()), 12, Style.GREEN, true))
	deck_box = HBoxContainer.new()
	deck_box.add_theme_constant_override("separation", 14)
	dv.add_child(deck_box)
	_fill_deck()
	dv.add_child(Style.label("// HARDWARE", 12, Style.AMBER, true))
	hw_box = GridContainer.new()
	hw_box.columns = 2
	hw_box.add_theme_constant_override("h_separation", 16)
	if Game.hardware.is_empty():
		hw_box.add_child(Style.label(L.t("nenhum") if defeat else L.t("nenhum - invasão pura"), 12, Style.DIM))
	for id in Game.hardware:
		var h := HardwareView.new(id, true)
		h.custom_minimum_size.x = 280
		hw_box.add_child(h)
	dv.add_child(hw_box)
	if defeat:
		var tl := Style.label(L.t("DICA: ") + (L.t(tip[0]) % tip[1] if not tip[1].is_empty() else L.t(tip[0])), 12, Style.CYAN)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dv.add_child(Control.new())
		dv.add_child(tl)
	deck_panel.modulate.a = 0.0
	right.add_child(deck_panel)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	hint = Style.label(L.t("[clique ou tecle para pular]"), 11, Style.DIM)
	foot.add_child(hint)
	foot.add_child(Style.spacer())
	buttons = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	var again := Style.button(L.t("TENTAR NOVAMENTE") if defeat else L.t("NOVA INVASÃO"), Style.GREEN, 240)
	again.custom_minimum_size.y = 44
	again.pressed.connect(func(): new_run.emit())
	buttons.add_child(again)
	var menu := Style.button(L.t("VOLTAR AO TERMINAL"), Style.CYAN, 240)
	menu.custom_minimum_size.y = 44
	menu.pressed.connect(func(): back.emit())
	buttons.add_child(menu)
	buttons.modulate.a = 0.0
	foot.add_child(buttons)
	vb.add_child(foot)

	flash = ColorRect.new()
	flash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	flash.mouse_filter = MOUSE_FILTER_IGNORE
	flash.color = Color(Style.RED, 0.0)
	add_child(flash)


func _stat(parent: Control, name: String, value: int, color: Color, fmt: Callable) -> void:
	var hb := HBoxContainer.new()
	hb.add_child(Style.label(L.t(name), 14, Style.DIM.lightened(0.3)))
	hb.add_child(Style.spacer())
	var l := Style.label(fmt.call(0), 15, color, true)
	hb.add_child(l)
	parent.add_child(hb)
	stat_labels.append([l, value, fmt])


func _fill_deck() -> void:
	var counts := {}
	for id in Game.deck:
		counts[id] = counts.get(id, 0) + 1
	var sc := 0.85 if not defeat else 0.72
	for id in Balance.SCRIPTS.keys():
		if not counts.has(id):
			continue
		var holder := Control.new()
		holder.custom_minimum_size = CardView.SIZE * sc + Vector2(0, 4)
		var cv := CardView.new(id, "shop")
		cv.scale = Vector2(sc, sc)
		cv.pivot_offset = Vector2.ZERO
		holder.add_child(cv)
		var badge := Style.label("x%d" % counts[id], 14, Style.TEXT, true)
		badge.add_theme_stylebox_override("normal", Style.box(Style.BG, Style.class_color(Balance.SCRIPTS[id].cls), 1, 0, 2))
		badge.position = Vector2(CardView.SIZE.x * sc - 26, CardView.SIZE.y * sc - 20)
		holder.add_child(badge)
		deck_box.add_child(holder)


func _pick(table: Array, value: int) -> Array:
	var r: Array = table[0]
	for k in table:
		if value >= k[0]:
			r = k
	return r


func _rank() -> Array:
	return _pick(RANKS, Game.best_upload)


func _profile() -> Array:
	return _pick(PROFILES, Game.phase + 1)


func _corp() -> String:
	return ["omnidyne", "kairos-bio", "vanta-corp", "halcyon"][Game.total_data % 4]


func _fake_ip() -> String:
	return "%d.%d.%d.%d" % [randi_range(11, 223), randi_range(0, 255), randi_range(0, 255), randi_range(1, 254)]


# ------------------------------------------------------------------ Animação

func _sfx(name: String, pitch := 1.0) -> Callable:
	return func():
		if not skipped:
			Sfx.play(name, pitch)


func _animate() -> void:
	master = create_tween()
	if defeat:
		master.tween_callback(_sfx("lose"))
		master.tween_property(flash, "color:a", 0.35, 0.06)
		master.tween_property(flash, "color:a", 0.0, 0.5)
	master.tween_property(term, "visible_ratio", 1.0, 0.9)
	master.tween_interval(0.15)
	# Título + frase (vitória: dó-mi-sol ascendente; derrota: descendente)
	var notes := [1.0, 0.84, 0.67] if defeat else [1.0, 1.26, 1.5]
	master.tween_callback(_sfx("note", notes[0]))
	master.tween_property(title, "modulate:a", 1.0, 0.12)
	master.tween_callback(_sfx("note", notes[1]))
	master.tween_property(subtitle, "modulate:a", 1.0, 0.12)
	master.tween_callback(_sfx("note", notes[2]))
	master.tween_interval(0.12)
	if not defeat:
		master.tween_callback(_sfx("win", 1.0))
	master.tween_interval(0.25)
	# Lista de firewalls
	for i in rows.size():
		var r: FirewallRow = rows[i]
		match r.mode:
			"broken":
				master.tween_callback(_sfx("tick", 1.0 + i * 0.06))
				master.tween_property(r, "progress", 1.0, 0.14)
				master.tween_interval(0.04)
			"caught":
				master.tween_interval(0.15)
				master.tween_callback(_sfx("fail"))
				master.tween_callback(_shake.bind(6.0))
				master.tween_property(r, "progress", 1.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				master.tween_interval(0.15)
			"out":
				master.tween_property(r, "progress", 1.0, 0.05)
	master.tween_interval(0.2)
	# Relatório contando
	master.tween_callback(_sfx("data", 1.2))
	var first := true
	for s in stat_labels:
		var l: Label = s[0]
		var fmt: Callable = s[2]
		var step := func(v: float): l.text = fmt.call(int(v))
		var t: MethodTweener
		if first:
			t = master.tween_method(step, 0.0, float(s[1]), 1.1)
			first = false
		else:
			t = master.parallel().tween_method(step, 0.0, float(s[1]), 1.1)
		t.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	# Carimbo
	rank_panel.pivot_offset = Vector2(125, 50)
	master.tween_callback(_sfx("stamp"))
	master.tween_callback(_shake.bind(8.0))
	master.tween_property(rank_panel, "modulate:a", 1.0, 0.08)
	master.parallel().tween_property(rank_panel, "scale", Vector2.ONE, 0.22).from(Vector2(1.8, 1.8)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	master.tween_interval(0.2)
	# Deck + botões
	master.tween_callback(_sfx("buy", 0.7 if defeat else 1.0))
	master.tween_property(deck_panel, "modulate:a", 1.0, 0.3)
	master.tween_property(buttons, "modulate:a", 1.0, 0.25)
	master.tween_callback(func(): hint.text = "")


func _shake(strength := 8.0) -> void:
	if skipped:
		return
	var tw := create_tween()
	for i in 6:
		tw.tween_property(root_box, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength, 0.03)
	tw.tween_property(root_box, "position", Vector2.ZERO, 0.04)


func skip() -> void:
	if master and master.is_valid() and master.is_running():
		skipped = true
		master.custom_step(60.0)
		flash.color.a = 0.0


func _input(e: InputEvent) -> void:
	var pressed: bool = (e is InputEventMouseButton or e is InputEventKey) and e.pressed
	if pressed and master and master.is_running():
		skip()
		get_viewport().set_input_as_handled()

class_name ShopScreen
extends Control
## Dark Web: compre Scripts, Hardware e expansões de RAM entre os Nós.

signal next_node

var offers_scripts: Array = []
var offers_hw: Array = []
var sold := {}
var reroll_cost := Balance.REROLL_BASE

var tokens_lbl: Label
var ui_root: Control
var relay := 0
var body: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if Game.test_boost > 0:
		Game.tokens += Game.test_boost
	_roll()
	relay = randi() % 900 + 100
	_build_ui()


## Reconstrói a interface no idioma atual (ofertas e compras são mantidas).
func retranslate() -> void:
	ui_root.queue_free()
	_build_ui()


func _build_ui() -> void:
	var m := MarginContainer.new()
	ui_root = m
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 18)
	add_child(m)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	m.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	var gt := GlitchText.new("DARK_WEB", 40, Style.MAGENTA)
	gt.custom_minimum_size.x = 250
	head.add_child(gt)
	var sub := VBoxContainer.new()
	sub.alignment = BoxContainer.ALIGNMENT_CENTER
	sub.add_child(Style.label(L.f("// mercado de exploits  ::  conexão anônima via tor-relay-%d", relay), 12, Style.DIM.lightened(0.2)))
	sub.add_child(Style.label(L.f("Nó %d/%d concluído. Próximo alvo: %s", [Game.phase + 1, Balance.TARGETS.size(), Balance.FIREWALLS[Game.phase + 1]]), 14, Style.TEXT))
	head.add_child(sub)
	head.add_child(Style.spacer())
	if Game.test_boost > 0:
		head.add_child(Style.label(L.f("[MODO TESTE: +%d TK]", Game.test_boost), 13, Style.MAGENTA, true))
	tokens_lbl = Style.label("", 30, Style.AMBER, true)
	head.add_child(tokens_lbl)
	vb.add_child(head)
	vb.add_child(HSeparator.new())

	body = HBoxContainer.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	vb.add_child(body)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	var nb := Game.phase + 1
	var info := L.f("PRÓXIMO: NÓ %02d  //  INTEGRIDADE %s", [nb + 1, Style.fmt(Game.target(nb))])
	if Game.is_boss(nb):
		info += "  //  !! BOSS: " + L.t(Game.boss(nb).name).to_upper()
	foot.add_child(Style.label(info, 14, Style.RED if Game.is_boss(nb) else Style.DIM.lightened(0.3), true))
	foot.add_child(Style.spacer())
	var go := Style.button(L.t("PRÓXIMO NÓ >>"), Style.GREEN, 240)
	go.set_meta("buy", "next")
	go.custom_minimum_size.y = 46
	go.add_theme_font_size_override("font_size", 20)
	go.pressed.connect(func(): next_node.emit())
	foot.add_child(go)
	vb.add_child(foot)
	_rebuild()


func _roll() -> void:
	var keys := Balance.SCRIPTS.keys()
	offers_scripts = []
	for i in 3:
		offers_scripts.append(keys[Game.rng.randi_range(0, keys.size() - 1)])
	var pool := []
	for id in Balance.HARDWARE.keys():
		if not Game.has_hw(id):
			pool.append(id)
	Game.shuffle(pool)
	offers_hw = pool.slice(0, Balance.SHOP_HW_SLOTS)
	sold.clear()


func _rebuild() -> void:
	tokens_lbl.text = "TK %d" % Game.tokens
	for c in body.get_children():
		c.queue_free()

	var left := VBoxContainer.new()
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	body.add_child(left)

	# Scripts
	left.add_child(Style.label(L.t("// SCRIPTS  ::  adicionados ao seu deck"), 13, Style.GREEN, true))
	var sr := HBoxContainer.new()
	sr.add_theme_constant_override("separation", 22)
	for i in offers_scripts.size():
		var id: String = offers_scripts[i]
		var key := "s%d" % i
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", 6)
		var cv := CardView.new(id, "shop")
		if sold.has(key):
			cv.dim = true
		slot.add_child(cv)
		var price: int = Balance.SCRIPTS[id].price
		slot.add_child(_buy_button(key, price, func(): Game.deck.append(id)))
		sr.add_child(slot)
	left.add_child(sr)

	# Hardware + Sistema
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 22)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	hv.add_child(Style.label(L.f("// HARDWARE  ::  passivas permanentes [%d/%d]", [Game.hardware.size(), Balance.MAX_HARDWARE]), 13, Style.AMBER, true))
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 14)
	if offers_hw.is_empty():
		hrow.add_child(Style.label(L.t("estoque esgotado"), 13, Style.DIM))
	for i in offers_hw.size():
		var id: String = offers_hw[i]
		var key := "h%d" % i
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", 6)
		var view := HardwareView.new(id)
		if sold.has(key):
			view.modulate.a = 0.35
		slot.add_child(view)
		var full := Game.hardware.size() >= Balance.MAX_HARDWARE
		var b := _buy_button(key, Balance.HARDWARE[id].price, func(): Game.hardware.append(id))
		if full and not sold.has(key):
			b.disabled = true
			b.text = L.t("SLOTS CHEIOS")
		slot.add_child(b)
		hrow.add_child(slot)
	hv.add_child(hrow)
	hr.add_child(hv)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	sv.add_child(Style.label(L.t("// SISTEMA"), 13, Style.CYAN, true))
	var ram := PanelContainer.new()
	ram.add_theme_stylebox_override("panel", Style.box(Style.PANEL, Color(Style.CYAN, 0.7), 1, 0, 10))
	ram.custom_minimum_size = Vector2(200, 128)
	var rv := VBoxContainer.new()
	rv.add_child(Style.label(L.t("EXPANSÃO DE MEMÓRIA"), 13, Style.CYAN, true))
	rv.add_child(Style.label(L.t("+1 RAM máxima"), 22, Style.TEXT, true))
	rv.add_child(Style.label(L.t("permanente  ::  repetível"), 11, Style.DIM.lightened(0.2)))
	rv.add_child(Style.label(L.f("RAM atual: %d", Game.max_ram()), 12, Style.TEXT))
	ram.add_child(rv)
	sv.add_child(ram)
	sv.add_child(_buy_button("", Balance.RAM_UPGRADE_PRICE, func(): Game.ram_upgrades += 1))
	hr.add_child(sv)
	left.add_child(hr)

	var rr := HBoxContainer.new()
	var reroll := Style.button(L.f("RECARREGAR OFERTAS [TK %d]", reroll_cost), Style.MAGENTA)
	reroll.set_meta("buy", "reroll")
	reroll.disabled = Game.tokens < reroll_cost
	reroll.pressed.connect(func():
		Game.tokens -= reroll_cost
		reroll_cost += 1
		Sfx.play("buy", 0.7)
		_roll()
		_rebuild())
	rr.add_child(reroll)
	left.add_child(rr)

	body.add_child(_build_system_panel())


func _buy_button(key: String, price: int, apply: Callable) -> Button:
	var b := Style.button(L.f("COMPRAR  TK %d", price), Style.AMBER)
	b.set_meta("buy", key if key != "" else "ram")
	if key != "" and sold.has(key):
		b.text = L.t("VENDIDO")
		b.disabled = true
		return b
	b.disabled = Game.tokens < price
	b.pressed.connect(func():
		if Game.tokens < price:
			Sfx.play("deny")
			return
		Game.tokens -= price
		apply.call()
		if key != "":
			sold[key] = true
		Sfx.play("buy")
		_rebuild())
	return b


func _build_system_panel() -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 300
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	p.add_child(vb)
	vb.add_child(Style.label(L.t("// SEU SISTEMA"), 13, Style.DIM.lightened(0.3), true))
	for pair in [
		["RAM máxima", str(Game.max_ram())],
		["Uploads por nó", str(Game.max_uploads())],
		["Descartes por nó", str(Balance.START_DISCARDS)],
		["Tamanho da mão", str(Game.hand_size())],
		["Juros próximo nó", "+%d TK" % Game.interest()],
	]:
		var hb := HBoxContainer.new()
		hb.add_child(Style.label(L.t(pair[0]), 13, Style.DIM.lightened(0.3)))
		hb.add_child(Style.spacer())
		hb.add_child(Style.label(pair[1], 13, Style.TEXT, true))
		vb.add_child(hb)
	vb.add_child(HSeparator.new())
	vb.add_child(Style.label(L.f("// DECK [%d scripts]", Game.deck.size()), 13, Style.GREEN, true))
	var counts := {}
	for id in Game.deck:
		counts[id] = counts.get(id, 0) + 1
	for id in Balance.SCRIPTS.keys():
		if counts.has(id):
			var c: Dictionary = Balance.SCRIPTS[id]
			var hb := HBoxContainer.new()
			hb.add_child(Style.label("[%s] %s" % [Style.class_tag(c.cls), L.t(c.name)], 13, Style.class_color(c.cls)))
			hb.add_child(Style.spacer())
			hb.add_child(Style.label("x%d" % counts[id], 13, Style.TEXT, true))
			vb.add_child(hb)
	vb.add_child(HSeparator.new())
	vb.add_child(Style.label("// HARDWARE", 13, Style.AMBER, true))
	if Game.hardware.is_empty():
		vb.add_child(Style.label(L.t("nenhum"), 12, Style.DIM))
	for id in Game.hardware:
		vb.add_child(HardwareView.new(id, true))
	return p

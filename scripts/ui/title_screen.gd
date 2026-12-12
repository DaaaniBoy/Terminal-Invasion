class_name TitleScreen
extends Control

signal start_game
signal options

var boot_lbl: Label
var boot_tw: Tween

const BOOT := [
	"> inicializando kernel lo-fi v0.1 ...",
	"> carregando scripts: ping, spam, ddos, repetidor, reativação",
	"> roteando via 7 proxies ...",
	"> 10 firewalls corporativos detectados",
	"> pronto. não seja rastreado.",
]


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(cc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.custom_minimum_size.x = 760
	cc.add_child(vb)

	vb.add_child(GlitchText.new("TERMINAL", 84, Style.GREEN))
	vb.add_child(GlitchText.new("INVASION", 84, Style.MAGENTA))
	var sub := Style.label(L.t("roguelike deckbuilder  //  quebre 10 firewalls antes de ser rastreado"), 14, Style.DIM.lightened(0.3))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	var term := PanelContainer.new()
	term.add_theme_stylebox_override("panel", Style.box(Color(Style.PANEL, 0.9), Color(Style.GREEN, 0.35), 1, 0, 12))
	var tl := Label.new()
	tl.text = "\n".join(BOOT.map(func(x): return L.t(x)))
	boot_lbl = tl
	tl.add_theme_font_size_override("font_size", 13)
	tl.add_theme_color_override("font_color", Style.GREEN)
	tl.visible_ratio = 0.0
	term.add_child(tl)
	vb.add_child(term)
	boot_tw = create_tween()
	boot_tw.tween_property(tl, "visible_ratio", 1.0, 2.0)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 14)
	var start := Style.button(L.t("INICIAR INVASÃO"), Style.GREEN, 240)
	start.custom_minimum_size.y = 48
	start.pressed.connect(func(): start_game.emit())
	bh.add_child(start)
	var help := Style.button(L.t("COMO JOGAR"), Style.CYAN, 180)
	help.custom_minimum_size.y = 48
	help.pressed.connect(_show_help)
	bh.add_child(help)
	var quit := Style.button(L.t("SAIR"), Style.RED, 120)
	quit.custom_minimum_size.y = 48
	quit.pressed.connect(func(): get_tree().quit())
	bh.add_child(quit)
	vb.add_child(Control.new())
	vb.add_child(bh)
	var foot := Style.label(L.t("ESC pausa  ::  F11 tela cheia  ::  F2 filtro CRT  ::  M mudo"), 11, Style.DIM)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(foot)

	# Engrenagem de opções (canto superior direito)
	var gear := OptionsMenu.GearButton.new()
	gear.tooltip_text = L.t("Opções")
	gear.position = Vector2(1280 - 52 - 22, 22)
	gear.pressed.connect(func(): options.emit())
	add_child(gear)
	var gl := Style.label(L.t("OPÇÕES"), 11, Color(Style.CYAN, 0.7), true)
	gl.position = Vector2(1280 - 52 - 22 - gl.get_minimum_size().x - 10, 39)
	add_child(gl)


## Recriada após trocar o idioma: mostra o texto inteiro sem a animação.
func skip_intro() -> void:
	if boot_tw:
		boot_tw.kill()
	boot_lbl.visible_ratio = 1.0


func _show_help() -> void:
	Overlay.open(self, L.t("COMO JOGAR"), Style.CYAN, [
		L.t("1. Clique nos Scripts da MÃO para colocá-los na FILA DE EXECUÇÃO. Clique na fila para devolver; arraste para reordenar."),
		L.t("2. Os Scripts executam da ESQUERDA para a DIREITA. Pontuação = DADOS x CLOCK RATE."),
		L.t("3. A soma da RAM da fila não pode passar da sua RAM máxima."),
		L.t("4. UPLOAD envia a fila contra o Firewall. DESCARTAR troca os scripts da fila (até %d) por novos.") % Balance.MAX_DISCARD_CARDS,
		L.t("5. Zere a INTEGRIDADE do Firewall antes de acabarem os Uploads, ou você será rastreado."),
		L.f("6. Tokens: +%d por vitória, +%d por Upload não usado e +1 de juros a cada %d guardados (máx. +%d). Gaste na DARK WEB.", [Balance.WIN_REWARD, Balance.EFFICIENCY_PER_UPLOAD, Balance.INTEREST_STEP, Balance.INTEREST_CAP]),
		L.t("[INJ] Injetores somam Dados  ::  [OTM] Otimizadores multiplicam o Clock  ::  [OPR] Operadores manipulam a ordem."),
		L.t("Atalhos: ESPAÇO = upload, D = descartar, S = ordenar mão."),
	], [[L.t("ENTENDIDO"), Callable()]])

extends Node
## Rode com: godot --headless --path . res://tests/test_victory.tscn
## Telas de fim (vitória e derrota): animação pula com clique, botões funcionam,
## e perder o último upload leva à tela RASTREADO.

var fails := 0
var main: Control


func check(name: String, ok: bool) -> void:
	print("  ", "ok  " if ok else "FAIL", " ", name)
	if not ok:
		fails += 1


func frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func click() -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = Vector2(5, 5)
		e.pressed = pressed
		Input.parse_input_event(e)
		await get_tree().process_frame


func press(text: String) -> void:
	for b in main.current.find_children("*", "Button", true, false):
		if b.text == text:
			b.pressed.emit()
	await frames(3)


func open_victory() -> EndScreen:
	Game.new_run()
	Game.phase = 9
	Game.total_data = 500000
	Game.best_upload = 120000
	Game.node_log = [{"score": 1000, "uploads": 2}]
	main.show_victory()
	await frames(3)
	return main.current


func _ready() -> void:
	Settings.volatile = true  # não lê nem grava as opções do jogador
	L.lang = "pt"
	check("fmt milhar", Style.fmt(1234567) == "1.234.567")
	check("fmt compacto bi", Style.fmt(2624400000) == "2,6 bi")
	check("fmt compacto quatri", Style.fmt(494138717027157632) == "494,1 quatri")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(3)

	var v: EndScreen = await open_victory()
	check("animação rodando no início", v.master.is_running() and v.buttons.modulate.a < 0.1)
	await click()
	await frames(2)
	check("clique pula a animação", not v.master.is_running() and is_equal_approx(v.buttons.modulate.a, 1.0))
	check("estatística final exibida", v.stat_labels[0][0].text == "500.000")
	check("classificação correta", v.rank_panel.find_children("*", "Label", true, false)[1].text == "HACKER DE ELITE")
	await press("NOVA INVASÃO")
	check("NOVA INVASÃO inicia run no Nó 01", main.current is NodeScreen and Game.phase == 0 and Game.node_log.is_empty())

	v = await open_victory()
	await get_tree().create_timer(7.0).timeout
	check("animação termina sozinha", not v.master.is_running() and is_equal_approx(v.buttons.modulate.a, 1.0))
	await press("VOLTAR AO TERMINAL")
	check("VOLTAR AO TERMINAL vai ao título", main.current is TitleScreen)

	# Derrota real: último upload sem destruir o firewall
	Game.new_run()
	Game.phase = 9
	main.show_node()
	await frames(3)
	var node: NodeScreen = main.current
	node.uploads_left = 1
	node.debug_fill()
	node._do_upload()
	await get_tree().create_timer(6.0).timeout
	var d = main.current
	check("perder leva à tela de derrota", d is EndScreen and d.defeat)
	check("nó da derrota registrado", not Game.failed_node.is_empty() and Game.failed_node.uploads == Game.max_uploads())
	await click()
	await frames(2)
	check("derrota: clique pula animação", not d.master.is_running() and is_equal_approx(d.buttons.modulate.a, 1.0))
	check("derrota: perfil pelo nó alcançado", d.rank_panel.find_children("*", "Label", true, false)[1].text == "QUASE LENDA")
	check("derrota: nó alcançado no relatório", d.stat_labels[0][0].text == "10/10")
	await press("TENTAR NOVAMENTE")
	check("TENTAR NOVAMENTE inicia run no Nó 01", main.current is NodeScreen and Game.phase == 0 and Game.failed_node.is_empty())

	print("FALHAS: ", fails)
	get_tree().quit(1 if fails > 0 else 0)

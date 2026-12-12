extends Node
## Rode com: godot --headless --path . res://tests/test_i18n.tscn
## Percorre todas as telas em inglês e falha se algum texto não tiver tradução;
## testa também a troca de idioma pelo menu de opções com uma run em andamento.

var fails := 0
var main: Control


func check(name: String, ok: bool) -> void:
	print("  ", "ok  " if ok else "FAIL", " ", name)
	if not ok:
		fails += 1


func frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Settings.volatile = true
	L.lang = "en"
	Settings.language = "en"
	_run()


func texts(root: Node) -> Array:
	var out := []
	for n in root.find_children("*", "", true, false):
		if (n is Label or n is Button) and n.text != "" and n.is_visible_in_tree():
			out.append(n.text)
	return out


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(3)
	check("título em inglês", texts(main).has("START INVASION") and texts(main).has("HOW TO PLAY"))
	main.current._show_help()
	await frames(2)
	main.open_options()
	await frames(2)
	check("opções em inglês", texts(main.options).has("LANGUAGE") and texts(main.options).has("FULLSCREEN"))
	main.options.close()

	# Todos os nós (inclui os 4 bosses), com upload e tela da Dark Web
	for phase in Balance.TARGETS.size():
		Game.new_run()
		Game.phase = phase
		Game.hardware = Balance.HARDWARE.keys().slice(0, 3)
		main.show_node()
		await frames(3)
		main.current.debug_fill()
		main.current._do_discard()
		main.current.debug_fill()
		main.current._do_upload()
		await get_tree().create_timer(6.0).timeout
		if phase < Balance.TARGETS.size() - 1:
			main.show_shop()
			await frames(3)
			main.open_pause()
			await frames(2)
			main.close_pause()
	check("nós e loja percorridos", true)

	# Fim de run: vitória e derrota (todas as dicas e perfis)
	main.show_end(false)
	await frames(3)
	main.current.skip()
	for tip in EndScreen.tips():
		L.t(tip[0])
	for r in EndScreen.RANKS + EndScreen.PROFILES:
		L.t(r[1])
	Game.phase = 4
	Game.failed_node = {"score": 100, "uploads": 3}
	main.show_end(true)
	await frames(3)
	main.current.skip()
	await frames(2)
	for id in Balance.SCRIPTS:
		CardView.new(id, "shop").free()
	for id in Balance.HARDWARE:
		HardwareView.new(id).free()
	check("textos sem tradução: %s" % str(L.missing.keys()), L.missing.is_empty())

	# Troca de idioma com run em andamento: a tela é reconstruída sem perder o estado
	Game.new_run()
	main.show_node()
	await frames(3)
	main.current.debug_fill()
	var queued: int = main.current.queue.size()
	main.open_pause()
	await frames(2)
	main._options_from_pause()
	await frames(2)
	Settings.set_language("pt")
	await frames(3)
	check("nó retraduzido para português", texts(main.current).has("ORDENAR MÃO") and not texts(main.current).has("SORT HAND"))
	check("fila preservada após troca", main.current.queue.size() == queued and queued > 0)
	check("opções retraduzidas", texts(main.options).has("IDIOMA"))
	main.options.close()
	await frames(2)
	check("volta ao menu de pausa em português", main.pause_menu != null and texts(main.pause_menu).has("CONTINUAR"))
	main.close_pause()
	Settings.set_language("en")
	await frames(3)
	check("nó retraduzido para inglês", texts(main.current).has("SORT HAND"))
	main.show_title()
	await frames(3)
	Settings.set_language("pt")
	await frames(3)
	check("título retraduzido", texts(main).has("INICIAR INVASÃO"))
	check("número em inglês", (func():
		L.lang = "en"
		var ok := Style.fmt(1234567) == "1,234,567" and Style.fmt(494138717027157632) == "494.1 Qa"
		L.lang = "pt"
		return ok).call())
	print("FALHAS: ", fails)
	get_tree().quit(1 if fails > 0 else 0)

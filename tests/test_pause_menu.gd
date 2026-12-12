extends Node
## Rode com: godot --headless --path . res://tests/test_pause_menu.tscn
## Testa o menu de pausa (ESC): continuar, reiniciar, voltar ao menu e pausa durante o upload.

var fails := 0
var main: Control


func check(name: String, ok: bool) -> void:
	print("  ", "ok  " if ok else "FAIL", " ", name)
	if not ok:
		fails += 1


func _ready() -> void:
	Settings.volatile = true  # não lê nem grava as opções do jogador
	L.lang = "pt"
	process_mode = PROCESS_MODE_ALWAYS
	_run()


func frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func esc() -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = pressed
		Input.parse_input_event(e)
		await get_tree().process_frame
	await frames(2)


func press(text: String) -> bool:
	for b in main.pause_root.find_children("*", "Button", true, false):
		if b.text == text and not b.is_queued_for_deletion():
			b.pressed.emit()
			await frames(3)
			return true
	print("    botão não encontrado: ", text)
	return false


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await frames(3)

	await esc()
	check("ESC no título não abre menu", main.pause_menu == null and not get_tree().paused)

	Game.new_run()
	main.show_node()
	await frames(3)
	await esc()
	check("ESC no nó abre menu e pausa", main.pause_menu != null and get_tree().paused)
	await esc()
	check("ESC de novo fecha e despausa", main.pause_menu == null and not get_tree().paused)

	await esc()
	await press("CONTINUAR")
	check("CONTINUAR fecha e despausa", main.pause_menu == null and not get_tree().paused)

	# Reiniciar: avança uma fase falsa e confirma que volta ao Nó 01
	Game.phase = 3
	Game.tokens = 99
	await esc()
	await press("REINICIAR")
	check("REINICIAR pede confirmação", main.pause_menu != null and get_tree().paused)
	await press("CANCELAR")
	check("CANCELAR volta ao menu de pausa", main.pause_menu != null and Game.phase == 3)
	await press("REINICIAR")
	await press("SIM")
	check("SIM reinicia a run no Nó 01", Game.phase == 0 and Game.tokens == Balance.START_TOKENS)
	check("após reiniciar: nó novo e despausado", main.current is NodeScreen and not get_tree().paused and main.pause_menu == null)

	# Pausa durante a animação do upload
	var node: NodeScreen = main.current
	node.debug_fill()
	node._do_upload()
	await frames(2)
	await esc()
	var left_before := node.uploads_left
	await get_tree().create_timer(2.5).timeout
	check("upload congela com o jogo pausado", node.busy and node.uploads_left == left_before)
	await esc()
	await get_tree().create_timer(5.0).timeout
	check("upload termina após continuar", node.uploads_left == left_before - 1)

	# Loja + voltar ao menu
	main.show_shop()
	await frames(3)
	await esc()
	check("ESC na Dark Web abre menu", main.pause_menu != null)
	await press("MENU")
	await press("SIM")
	check("MENU > SIM volta ao título", main.current is TitleScreen and not get_tree().paused and main.pause_menu == null)

	print("FALHAS: ", fails)
	get_tree().quit(1 if fails > 0 else 0)

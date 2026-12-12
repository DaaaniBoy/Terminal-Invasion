extends Node
## Rode com: godot --headless --path . res://tests/test_help_overlay.tscn
## Abre "COMO JOGAR" na tela de título, clica em ENTENDIDO e confirma que o painel fechou.


func _ready() -> void:
	Settings.volatile = true  # não lê nem grava as opções do jogador
	L.lang = "pt"
	_run()


func _run() -> void:
	await get_tree().process_frame
	var title := TitleScreen.new()
	add_child(title)
	await get_tree().process_frame
	var before := title.get_child_count()
	title._show_help()
	await get_tree().process_frame
	var opened := title.get_child_count() == before + 1
	var btn: Button = null
	for b in title.find_children("*", "Button", true, false):
		if b.text == "ENTENDIDO":
			btn = b
	var found := btn != null
	if found:
		btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var closed := title.get_child_count() == before
	print("abriu=", opened, " botao=", found, " fechou=", closed)
	get_tree().quit(0 if opened and found and closed else 1)

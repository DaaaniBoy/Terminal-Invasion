extends Control
## Gerenciador de telas: Título -> Nó -> Dark Web -> Nó ... -> Vitória.

var screen_root: Control
var current: Control
var crt: ColorRect
var pause_root: Control
var pause_menu: Control
var options: OptionsMenu


func _ready() -> void:
	# Main sempre processa (para ouvir o ESC com o jogo pausado);
	# as telas ficam pausáveis e congelam junto com as animações.
	process_mode = PROCESS_MODE_ALWAYS
	theme = Style.build_theme()
	add_child(Backdrop.new())
	screen_root = Control.new()
	screen_root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	screen_root.mouse_filter = MOUSE_FILTER_IGNORE
	screen_root.process_mode = PROCESS_MODE_PAUSABLE
	add_child(screen_root)

	var pl := CanvasLayer.new()
	pl.layer = 5
	add_child(pl)
	pause_root = Control.new()
	pause_root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pause_root.mouse_filter = MOUSE_FILTER_IGNORE
	pause_root.theme = theme  # CanvasLayer não herda o tema
	pl.add_child(pause_root)

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	crt = ColorRect.new()
	crt.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	crt.mouse_filter = MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/crt.gdshader")
	crt.material = mat
	layer.add_child(crt)
	crt.visible = Settings.crt
	Settings.language_changed.connect(_on_language_changed)

	_handle_args()


func _switch(s: Control) -> void:
	close_pause()
	if current:
		current.queue_free()
	current = s
	screen_root.add_child(s)
	s.modulate.a = 0.0
	s.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(s, "modulate:a", 1.0, 0.25)


func show_title() -> void:
	var s := TitleScreen.new()
	s.start_game.connect(func():
		Game.new_run()
		show_node())
	s.options.connect(open_options)
	_switch(s)


func show_node() -> void:
	var s := NodeScreen.new()
	s.won.connect(_on_won)
	s.lost.connect(show_defeat)
	_switch(s)


func _on_won() -> void:
	if Game.phase >= Balance.TARGETS.size() - 1:
		show_victory()
	else:
		show_shop()


func show_shop() -> void:
	var s := ShopScreen.new()
	s.next_node.connect(func():
		Game.phase += 1
		show_node())
	_switch(s)


func show_victory() -> void:
	show_end(false)


func show_defeat() -> void:
	show_end(true)


func show_end(defeat: bool) -> void:
	var s := EndScreen.new(defeat)
	s.back.connect(show_title)
	s.new_run.connect(_restart_run)
	_switch(s)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_F11:
				Settings.set_fullscreen(get_window().mode != Window.MODE_FULLSCREEN)
				_refresh_options()
			KEY_F2:
				Settings.set_crt(not Settings.crt)
				crt.visible = Settings.crt
				_refresh_options()
			KEY_M:
				Settings.set_muted(not Settings.muted)
				_refresh_options()
			KEY_ESCAPE:
				toggle_pause()


# ------------------------------------------------------------------ Pausa (ESC)

func can_pause() -> bool:
	return current is NodeScreen or current is ShopScreen


func toggle_pause() -> void:
	if options:
		return
	if pause_menu:
		close_pause()
	elif can_pause():
		open_pause()


func open_pause() -> void:
	get_tree().paused = true
	Sfx.play("click")
	var where := L.f("NÓ %02d/%02d", [Game.phase + 1, Balance.TARGETS.size()])
	if current is ShopScreen:
		where = L.f("DARK WEB (após o nó %02d)", Game.phase + 1)
	var m := Overlay.open(pause_root, L.t("PAUSADO"), Style.CYAN, [
		[L.t("Local"), where, Style.TEXT],
		[L.t("Tokens"), "TK %d" % Game.tokens, Style.AMBER],
		L.t("[ESC] para continuar."),
	], [
		[L.t("CONTINUAR"), close_pause, Style.GREEN],
		[L.t("OPÇÕES"), _options_from_pause, Style.CYAN],
		[L.t("REINICIAR"), _confirm.bind("REINICIAR?", "A run atual será perdida e uma nova invasão começará do Nó 01.", _restart_run), Style.AMBER],
		[L.t("MENU"), _confirm.bind("VOLTAR AO MENU?", "A run atual será perdida.", _to_title), Style.RED],
	], 170)
	_set_pause_menu(m)


func _confirm(title: String, text: String, action: Callable) -> void:
	_set_pause_menu(Overlay.open(pause_root, L.t(title), Style.AMBER, [L.t(text)], [
		[L.t("SIM"), action, Style.RED],
		[L.t("CANCELAR"), open_pause, Style.GREEN],
	]))


func _set_pause_menu(m: Control) -> void:
	if pause_menu:
		pause_menu.queue_free()
	pause_menu = m


func close_pause() -> void:
	if pause_menu:
		pause_menu.queue_free()
		pause_menu = null
	get_tree().paused = false


# ------------------------------------------------------------------ Opções

func open_options() -> void:
	if options:
		return
	options = OptionsMenu.new()
	options.changed.connect(func(): crt.visible = Settings.crt)
	options.closed.connect(func(): options = null)
	pause_root.add_child(options)


func _options_from_pause() -> void:
	_set_pause_menu(null)
	open_options()
	options.closed.connect(open_pause)


## Atualiza o menu de opções aberto quando um atalho muda algo.
func _refresh_options() -> void:
	if options:
		options._build()


func _on_language_changed() -> void:
	if current is TitleScreen:
		var t := TitleScreen.new()
		t.start_game.connect(func():
			Game.new_run()
			show_node())
		t.options.connect(open_options)
		current.queue_free()
		current = t
		screen_root.add_child(t)
		t.skip_intro()
	elif current and current.has_method("retranslate"):
		current.retranslate()


func _restart_run() -> void:
	Game.new_run()
	show_node()


func _to_title() -> void:
	show_title()


## Argumentos de depuração (após "--"):
##   --screen=title|node|shop|victory|defeat  --phase=N  --tokens=N  --hw=a,b  --fakerun  --uploads=N
##   --autoplay [--seed=N --speed=X --shots=pasta --quit --boost=N]  (bot de teste visual)
##   --fill  --upload  --pause  --options  --lang=pt|en  --shot=caminho.png  --delay=segundos
func _handle_args() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if args.has("boost"):
		Game.test_boost = int(args.boost)
	if args.has("seed"):
		Game.forced_seed = int(args.seed)
	if args.has("autoplay"):
		var bot := AutoPlayer.new()
		bot.main = self
		bot.shots_dir = String(args.get("shots", ""))
		bot.quit_on_end = args.has("quit")
		Engine.time_scale = float(args.get("speed", "1"))
		add_child(bot)
	if args.has("screen"):
		Game.new_run()
		Game.phase = int(args.get("phase", "0"))
		Game.tokens = int(args.get("tokens", str(Game.tokens)))
		if args.has("hw"):
			Game.hardware = Array(String(args.hw).split(","))
		if args.has("fakerun"):  # run fictícia para visualizar a tela de vitória
			for i in Balance.TARGETS.size():
				Game.node_log.append({"score": int(Balance.TARGETS[i] * randf_range(1.02, 1.4)), "uploads": randi_range(1, 3)})
				Game.total_data += Game.node_log[i].score
			Game.best_upload = int(Balance.TARGETS[9] * 0.6)
			Game.deck.append_array(["repetidor", "repetidor", "reativacao", "spam", "ping"])
			Game.run_start_ms -= 1000 * (23 * 60 + 41)
	match args.get("screen", "title"):
		"node":
			show_node()
		"shop":
			show_shop()
		"victory":
			show_victory()
		"defeat":
			if args.has("fakerun"):
				Game.node_log = Game.node_log.slice(0, Game.phase)
				Game.failed_node = {"score": int(Game.target() * 0.73), "uploads": 3}
			show_defeat()
		_:
			show_title()
	if not args.has("shot"):
		return
	await get_tree().process_frame
	if args.has("uploads") and current is NodeScreen:
		current.uploads_left = int(args.uploads)
	if args.has("fill") and current.has_method("debug_fill"):
		current.debug_fill()
	if args.has("upload") and current.has_method("_do_upload"):
		current._do_upload()
	if args.has("pause"):
		open_pause()
	if args.has("options"):
		open_options()
	await get_tree().create_timer(float(args.get("delay", "1.0"))).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args.shot)
	get_tree().quit()

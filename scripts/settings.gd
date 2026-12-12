extends Node
## Opções do jogador (idioma, janela, CRT, som), salvas em user://settings.cfg.

signal language_changed

const PATH := "user://settings.cfg"
const BASE := Vector2i(1280, 720)
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160),
]

var language := "pt"
var fullscreen := false
var resolution := BASE
var crt := true
var muted := false
## Em testes automáticos (--shot / --autoplay) nada é lido nem salvo.
var volatile := false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	language = "pt" if OS.get_locale_language() == "pt" else "en"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot") or a == "--autoplay" or a == "--test":
			volatile = true
	if not volatile:
		var cf := ConfigFile.new()
		if cf.load(PATH) == OK:
			language = cf.get_value("game", "language", language)
			fullscreen = cf.get_value("video", "fullscreen", fullscreen)
			resolution = cf.get_value("video", "resolution", resolution)
			crt = cf.get_value("video", "crt", crt)
			muted = cf.get_value("audio", "muted", muted)
	else:
		language = "pt"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lang="):
			language = a.substr(7)
	if not L.LANGS.has(language):
		language = "en"
	L.lang = language
	Sfx.muted = muted
	if not volatile:
		apply_window.call_deferred()


func save() -> void:
	if volatile:
		return
	var cf := ConfigFile.new()
	cf.set_value("game", "language", language)
	cf.set_value("video", "fullscreen", fullscreen)
	cf.set_value("video", "resolution", resolution)
	cf.set_value("video", "crt", crt)
	cf.set_value("audio", "muted", muted)
	cf.save(PATH)


func set_language(l: String) -> void:
	if l == language:
		return
	language = l
	L.lang = l
	save()
	language_changed.emit()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	save()
	apply_window()


func set_resolution(r: Vector2i) -> void:
	resolution = r
	save()
	apply_window()


func set_muted(on: bool) -> void:
	muted = on
	Sfx.muted = on
	save()


func set_crt(on: bool) -> void:
	crt = on
	save()


## Resoluções de janela que cabem na tela atual.
func available_resolutions() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var scr := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	for r in RESOLUTIONS:
		if r == BASE or (scr.x <= 0) or (r.x <= scr.x and r.y <= scr.y):
			out.append(r)
	return out


func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var w := get_window()
	if fullscreen:
		w.mode = Window.MODE_FULLSCREEN
		return
	if w.mode != Window.MODE_WINDOWED:
		w.mode = Window.MODE_WINDOWED
		await get_tree().process_frame
	w.size = resolution
	var r := DisplayServer.screen_get_usable_rect(w.current_screen)
	w.position = r.position + (r.size - w.size) / 2

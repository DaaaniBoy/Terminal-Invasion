class_name AutoPlayer
extends Node
## Bot de teste visual: joga uma run inteira pela interface real
## (clica nas cartas, Upload, Descartar, compra na Dark Web, avança as telas).
## Ative com:  godot --path . -- --autoplay [--seed=N] [--speed=1.5] [--shots=pasta] [--quit]

# Motor de combo: Ping · Reativação · Repetidor · Reativação (Repetidor entre dois Operadores)
const HW_CORE := ["mem_ram", "exp_oti", "exp_ope"]
const HW_EXTRA := ["exp_inj", "proxy"]
const WANTED_SCRIPTS := ["reativacao", "repetidor"]
const DISCARD_ORDER := {"ddos": 0, "ping": 1, "spam": 2, "repetidor": 3, "reativacao": 4}

var main: Node
var delay := 0.35
var shots_dir := ""
var quit_on_end := false

var _cool := 0.0
var _acting := false
var _last_screen: Object
var _ended := false
var _rerolls := 0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if shots_dir != "":
		DirAccess.make_dir_recursive_absolute(shots_dir)
	_log("bot ativo  seed=%d  speed=%.1f" % [Game.forced_seed, Engine.time_scale])


func _process(d: float) -> void:
	if _acting or main == null:
		return
	_cool -= d
	if _cool > 0.0:
		return
	var cur: Node = main.current
	if cur == null or cur.is_queued_for_deletion():
		return
	if cur != _last_screen:
		_last_screen = cur
		_rerolls = 0
		_cool = 0.8
		return
	_acting = true
	await _act(cur)
	_acting = false
	_cool = delay


func _act(cur: Node) -> void:
	if cur is TitleScreen:
		_press(cur, "INICIAR INVASÃO")
	elif cur is NodeScreen:
		var win_btn := _find(cur, "ACESSAR DARK WEB >>")
		if win_btn == null:
			win_btn = _find(cur, "FINALIZAR INVASÃO")
		if win_btn:
			_log("NÓ %02d QUEBRADO  (%s / %s)  uploads restantes %d  -> TK %d" % [
				Game.phase + 1, Style.fmt(cur.total_score), Style.fmt(cur.target), cur.uploads_left, Game.tokens])
			await _shot("n%02d_vitoria" % (Game.phase + 1))
			win_btn.pressed.emit()
		elif not cur.busy:
			await _play_turn(cur)
	elif cur is ShopScreen:
		await _shop_step(cur)
	elif cur is EndScreen:
		if _ended or cur.master.is_running():
			return
		_ended = true
		await _shot("fim_" + ("derrota" if cur.defeat else "vitoria"))
		var res := "DERROTA no nó %02d" % (Game.phase + 1) if cur.defeat else "VITÓRIA - 10/10 nós"
		_log("RESULTADO: %s  | dados %s | melhor upload %s | hardware %s | deck %d" % [
			res, Style.fmt(Game.total_data), Style.fmt(Game.best_upload), str(Game.hardware), Game.deck.size()])
		print("AUTOPLAY_RESULT=", "DEFEAT" if cur.defeat else "VICTORY", " NODE=", Game.phase + 1, " SEED=", Game.run_seed)
		if quit_on_end:
			get_tree().quit(2 if cur.defeat else 0)


# ------------------------------------------------------------------ Nó

func _play_turn(node: NodeScreen) -> void:
	if node.uploads_left == Game.max_uploads() and node.discards_left == Game.max_discards() and node.total_score == 0:
		await _shot("n%02d_inicio" % (Game.phase + 1))
	var remaining := node.target - node.total_score
	var best := best_sequence(node.hand)
	var need_per := float(remaining) / maxi(1, node.uploads_left)
	if best.score < remaining and node.discards_left > 0 and best.score < need_per:
		var keep: Array = best.seq.duplicate()
		var disc := []
		for id in node.hand:
			if id in keep:
				keep.erase(id)
			else:
				disc.append(id)
		disc.sort_custom(func(a, b): return DISCARD_ORDER[a] < DISCARD_ORDER[b])
		disc = disc.slice(0, Balance.MAX_DISCARD_CARDS)
		if not disc.is_empty():
			_log("nó %02d  descarta %s  (melhor %s < necessário %s/upload)" % [
				Game.phase + 1, str(disc), Style.fmt(best.score), Style.fmt(int(need_per))])
			for id in disc:
				_click_hand(node, id)
				await _wait(0.1)
			await _wait(0.25)
			node.discard_btn.pressed.emit()
			return
	if best.seq.is_empty():
		return
	_log("nó %02d  upload %s = %s  (faltam %s, uploads %d)" % [
		Game.phase + 1, str(best.seq), Style.fmt(best.score), Style.fmt(remaining), node.uploads_left])
	for id in best.seq:
		_click_hand(node, id)
		await _wait(0.12)
	await _wait(0.3)
	node.upload_btn.pressed.emit()


## Busca exaustiva da melhor sequência ordenada que cabe na RAM.
func best_sequence(hand: Array) -> Dictionary:
	var counts := {}
	for id in hand:
		counts[id] = counts.get(id, 0) + 1
	var best := {"seq": [], "score": -1}
	_dfs([], 0, counts, best)
	return best


func _dfs(seq: Array, ram: int, counts: Dictionary, best: Dictionary) -> void:
	if not seq.is_empty():
		var s: int = Scorer.run(seq, Game.hardware, Game.clock_cap()).score
		if s > best.score or (s == best.score and seq.size() < best.seq.size()):
			best.score = s
			best.seq = seq.duplicate()
	if seq.size() >= Balance.MAX_QUEUE:
		return
	for id in counts.keys():
		if counts[id] <= 0:
			continue
		var cost: int = Balance.SCRIPTS[id].ram + (Game.first_card_tax() if seq.is_empty() else 0)
		if ram + cost > Game.max_ram():
			continue
		counts[id] -= 1
		seq.append(id)
		_dfs(seq, ram + cost, counts, best)
		seq.pop_back()
		counts[id] += 1


func _click_hand(node: NodeScreen, id: String) -> void:
	for v in node.hand_box.get_children():
		if not v.is_queued_for_deletion() and v.card_id == id:
			v.clicked.emit(v)
			return


# ------------------------------------------------------------------ Loja

func _shop_step(shop: ShopScreen) -> void:
	# 1) Hardware do motor de combo; extras só depois do núcleo completo
	var core_done := HW_CORE.all(func(h): return Game.has_hw(h))
	var owned_power := Game.hardware.any(func(h): return h in ["mem_ram", "exp_inj"])
	var early := Game.phase < 4 and not owned_power   # precisa de força antes do Boss 1
	var wish: Array = (["mem_ram", "exp_inj"] if early else []) + HW_CORE + (HW_EXTRA if core_done else [])
	for hid in wish:
		for i in shop.offers_hw.size():
			if shop.offers_hw[i] == hid:
				var b := _buy_btn(shop, "h%d" % i)
				if b and not b.disabled:
					_log("loja  compra hardware %s (TK %d)" % [hid, Game.tokens])
					b.pressed.emit()
					return
	# 2) Expansão de RAM (depois do núcleo, ou se não há como chegar nele)
	var rb := _buy_btn(shop, "ram")
	if rb and not rb.disabled and (core_done or Game.phase >= 7 or (Game.phase >= 3 and Game.has_hw("mem_ram"))):
		_log("loja  compra +1 RAM (TK %d)" % Game.tokens)
		rb.pressed.emit()
		return
	# 3) Scripts de combo, mantendo reserva
	for i in shop.offers_scripts.size():
		var id: String = shop.offers_scripts[i]
		var n_have := Game.deck.count(id)
		var reserve := 12 if not core_done else 0
		if early:
			reserve = 99   # guarda para o hardware
		if id in WANTED_SCRIPTS and n_have < 5 and Game.tokens - Balance.SCRIPTS[id].price >= reserve:
			var b := _buy_btn(shop, "s%d" % i)
			if b and not b.disabled:
				_log("loja  compra script %s (TK %d)" % [id, Game.tokens])
				b.pressed.emit()
				return
	# 4) Recarregar se sobra dinheiro e não há hardware útil
	var rr := _buy_btn(shop, "reroll")
	var min_hw: int = Balance.HARDWARE.values().map(func(h): return h.price).min()
	var hunt := early and Game.tokens >= min_hw + shop.reroll_cost
	if rr and not rr.disabled and _rerolls < 3 and (hunt or Game.tokens >= min_hw + 9) and Game.hardware.size() < Balance.MAX_HARDWARE:
		_rerolls += 1
		_log("loja  recarrega ofertas (TK %d)" % Game.tokens)
		rr.pressed.emit()
		return
	# 5) Próximo nó
	await _shot("n%02d_loja" % (Game.phase + 1))
	_log("loja  segue para o nó %02d com TK %d" % [Game.phase + 2, Game.tokens])
	_buy_btn(shop, "next").pressed.emit()


func _buy_btn(shop: Node, key: String) -> Button:
	for b in shop.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and b.get_meta("buy", "") == key:
			return b
	return null


# ------------------------------------------------------------------ util

func _find(root: Node, text: String) -> Button:
	for b in root.find_children("*", "Button", true, false):
		if b.text == L.t(text) and not b.is_queued_for_deletion():
			return b
	return null


func _press(root: Node, text: String) -> void:
	var b := _find(root, text)
	if b:
		b.pressed.emit()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(name: String) -> void:
	if shots_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(name + ".png"))


func _log(t: String) -> void:
	print("[BOT] ", t)

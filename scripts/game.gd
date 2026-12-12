extends Node
## Estado da run (autoload "Game").

var phase := 0
var tokens := 0
var deck: Array = []
var hardware: Array = []
var ram_upgrades := 0
var best_upload := 0
var total_data := 0
var node_log: Array = []      # [{score, uploads}] por nó vencido
var run_start_ms := 0
var failed_node := {}         # {score, uploads} do nó onde foi rastreado
var rng := RandomNumberGenerator.new()  # sorteios de jogo (deck, loja)
var forced_seed := -1         # >= 0: toda run nova usa esta semente (testes)
var run_seed := 0
var test_boost := 0           # MODO TESTE: Tokens extras a cada Dark Web (--boost=N)


func new_run() -> void:
	if forced_seed >= 0:
		rng.seed = forced_seed
	else:
		rng.randomize()
	run_seed = rng.seed
	phase = 0
	tokens = Balance.START_TOKENS
	deck = Balance.STARTING_DECK.duplicate()
	hardware = []
	ram_upgrades = 0
	best_upload = 0
	total_data = 0
	node_log = []
	failed_node = {}
	run_start_ms = Time.get_ticks_msec()


func has_hw(id: String) -> bool:
	return id in hardware


func boss(p := -1) -> Dictionary:
	return Balance.BOSSES.get(phase if p < 0 else p, {})


func is_boss(p := -1) -> bool:
	return not boss(p).is_empty()


func mod() -> String:
	return boss().get("mod", "")


func target(p := -1) -> int:
	return Balance.TARGETS[phase if p < 0 else p]


func firewall_name() -> String:
	return Balance.FIREWALLS[phase]


func max_ram() -> int:
	var r := Balance.START_RAM + ram_upgrades
	if has_hw("mem_ram"):
		r += 3
	if mod() == "zero_day":
		r -= Balance.ZERO_DAY_RAM_PENALTY
	return r


func max_uploads() -> int:
	var u := Balance.START_UPLOADS
	if has_hw("proxy"):
		u += 1
	if mod() == "cache_corrupt":
		u -= 1
	return u


func max_discards() -> int:
	return 1 if mod() == "zero_day" else Balance.START_DISCARDS


func hand_size() -> int:
	return Balance.START_HAND + (2 if has_hw("cache") else 0)


func clock_cap() -> float:
	return Balance.CLOCK_LOCK_CAP if mod() == "clock_lock" else 0.0


func first_card_tax() -> int:
	return 1 if mod() == "encrypted" else 0


func seq_ram(seq: Array) -> int:
	var total := 0
	for id in seq:
		total += Balance.SCRIPTS[id].ram
	if not seq.is_empty():
		total += first_card_tax()
	return total


func interest() -> int:
	return mini(Balance.INTEREST_CAP, tokens / Balance.INTEREST_STEP)


func compute_reward(uploads_left: int) -> Dictionary:
	var r := {
		"base": Balance.WIN_REWARD,
		"eff": Balance.EFFICIENCY_PER_UPLOAD * uploads_left,
		"interest": interest(),
	}
	r["total"] = r.base + r.eff + r.interest
	return r


func run_seconds() -> int:
	return int((Time.get_ticks_msec() - run_start_ms) / 1000)


func uploads_used() -> int:
	var n := 0
	for e in node_log:
		n += int(e.uploads)
	return n


## Embaralha com o RNG da run (reproduzível com semente).
func shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t

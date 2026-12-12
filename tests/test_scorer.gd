extends SceneTree
## Rode com: godot --headless --path . -s tests/test_scorer.gd

var fails := 0


func check(name: String, got, want) -> void:
	if got == want:
		print("  ok   ", name)
	else:
		fails += 1
		print("  FAIL ", name, "  got=", got, " want=", want)


func _init() -> void:
	print("Scorer tests")
	check("vazio", Scorer.run([], []).score, 0)
	check("ping", Scorer.run(["ping"], []).score, 100)
	check("ping+spam", Scorer.run(["ping", "spam"], []).score, 500)
	check("repetidor ok", Scorer.run(["ping", "repetidor", "ping"], []).score, 600)
	check("repetidor classes diferentes", Scorer.run(["ping", "repetidor", "reativacao"], []).score, 100)
	check("repetidor na borda falha", Scorer.run(["repetidor", "ping"], []).score, 100)
	check("reativacao injetor", Scorer.run(["spam", "reativacao"], []).score, 800)
	check("reativacao primeira falha", Scorer.run(["reativacao", "ping"], []).score, 100)
	# Ping Rep Ping Reat(->Ping) : dados 300, clock 3
	check("reativa ping apos rep", Scorer.run(["ping", "repetidor", "ping", "reativacao"], []).score, 900)
	# Reat reativando Repetidor: Ping Rep Reat Ping -> Rep vizinhos ping/reat falha
	check("rep vizinho operador falha", Scorer.run(["ping", "repetidor", "reativacao", "ping"], []).score, 200)
	check("expertise injetor", Scorer.run(["ping"], ["exp_inj"]).score, 200)
	check("expertise otimizador", Scorer.run(["ping", "repetidor", "ping"], ["exp_oti"]).score, 1800)
	check("expertise operador", Scorer.run(["spam", "reativacao"], ["exp_ope"]).score, 1200)
	check("reat não reativa operador", Scorer.run(["spam", "reativacao", "reativacao"], []).score, 800)
	check("clock cap", Scorer.run(["ping", "repetidor", "ping"], ["exp_oti"], 3.0).score, 600)

	print("Formato / limites")
	check("teto de pontuação", Scorer.safe_int(1e30), Scorer.MAX_SCORE)
	check("soma com teto", Scorer.add_safe(Scorer.MAX_SCORE - 5, 100), Scorer.MAX_SCORE)
	var chain := ["spam", "reativacao", "repetidor"]
	for k in 9:
		chain.append("reativacao")
	var huge: int = Scorer.run(chain, ["exp_oti", "exp_ope", "exp_inj"]).score
	check("cadeia gigante não fica negativa", huge > 0, true)

	print("Game tests")
	var g = load("res://scripts/game.gd").new()
	g.new_run()
	check("ram inicial", g.max_ram(), 5)
	check("uploads iniciais", g.max_uploads(), 3)
	g.phase = 2
	check("boss1 taxa ram", g.seq_ram(["ping", "ping"]), 3)
	g.phase = 8
	check("boss3 upload", g.max_uploads(), 2)
	g.phase = 0
	g.tokens = 37
	check("juros", g.interest(), 3)
	g.tokens = 200
	check("teto juros", g.interest(), 5)
	check("recompensa", g.compute_reward(2).total, Balance.WIN_REWARD + 2 * Balance.EFFICIENCY_PER_UPLOAD + Balance.INTEREST_CAP)

	print("FALHAS: ", fails)
	g.free()
	quit(1 if fails > 0 else 0)

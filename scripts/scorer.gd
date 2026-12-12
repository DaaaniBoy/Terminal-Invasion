class_name Scorer
extends RefCounted
## Executa uma sequência de scripts da esquerda para a direita.
## Pontuação = Dados x Clock Rate. Retorna também a lista de passos para animação.

static func run(seq: Array, hardware: Array, clock_cap := 0.0) -> Dictionary:
	var st := {"data": 0, "clock": Balance.BASE_CLOCK, "steps": []}
	for i in seq.size():
		_activate(i, seq, hardware, clock_cap, st, false)
	st["score"] = safe_int(st.data * st.clock)
	return st


const MAX_SCORE := 9000000000000000000  # teto seguro (int64 ~9,22e18)


static func safe_int(v: float) -> int:
	if is_nan(v) or v >= float(MAX_SCORE):
		return MAX_SCORE
	return int(round(v))


static func add_safe(a: int, b: int) -> int:
	return MAX_SCORE if a >= MAX_SCORE - b else a + b


static func times_for(cls: String, hardware: Array) -> int:
	return 2 if Balance.EXPERTISE_BY_CLASS[cls] in hardware else 1


static func _cls(id: String) -> String:
	return Balance.SCRIPTS[id].cls


static func _activate(i: int, seq: Array, hw: Array, cap: float, st: Dictionary, reactivated: bool) -> void:
	var c: Dictionary = Balance.SCRIPTS[seq[i]]
	for t in times_for(c.cls, hw):
		match c.cls:
			Balance.INJ:
				st.data += c.data
				_step(st, i, "data", true, "+%d" % c.data, reactivated)
			Balance.OTI:
				var ok: bool = i > 0 and i < seq.size() - 1 and _cls(seq[i - 1]) == _cls(seq[i + 1])
				if ok:
					st.clock *= c.mult
					if cap > 0.0:
						st.clock = minf(st.clock, cap)
					_step(st, i, "clock", true, "x%d" % int(c.mult), reactivated)
				else:
					_step(st, i, "clock", false, "FALHA", reactivated)
			Balance.OPE:
				# Não reativa outro Operador (evita cadeias exponenciais)
				if i > 0 and _cls(seq[i - 1]) != Balance.OPE:
					_step(st, i, "react", true, "<< REATIVA", reactivated)
					_activate(i - 1, seq, hw, cap, st, true)
				else:
					_step(st, i, "react", false, "FALHA", reactivated)


static func _step(st: Dictionary, i: int, kind: String, ok: bool, text: String, reactivated: bool) -> void:
	st.steps.append({
		"index": i, "kind": kind, "ok": ok, "text": text,
		"data": st.data, "clock": st.clock, "reactivated": reactivated,
	})

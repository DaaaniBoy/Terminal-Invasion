class_name Balance
extends RefCounted
## Todos os números de design num só lugar (GDD seções 3-6).
## Ajuste aqui para rebalancear o jogo.
##
## REBALANCEAMENTO v0.2 (medido com o bot: godot --path . -- --autoplay --quit --seed=N)
## Com os números do GDD o bot vencia 0/16 runs (muro no Boss 1 e no Boss 2) e,
## quando montava o combo, chegava a 494 quatrilhões num upload. Valores atuais:
## 49/96 vitórias (51%), mortes espalhadas (Boss Final 28%, Boss 2 7%, demais <7%),
## melhor upload típico 200-600 mil. Diferenças em relação ao GDD marcadas com "GDD:".

const INJ := "INJETOR"
const OTI := "OTIMIZADOR"
const OPE := "OPERADOR"

# --- Status iniciais (GDD 3 / 7) ---
const START_RAM := 5
const START_UPLOADS := 3
const START_DISCARDS := 3      # GDD não define; valor de protótipo
const START_HAND := 7          # GDD não define; valor de protótipo
const START_TOKENS := 10        # GDD não define
const MAX_QUEUE := 9
const MAX_HARDWARE := 5
const MAX_DISCARD_CARDS := 5
const BASE_CLOCK := 1.0
const CLOCK_LOCK_CAP := 9.0     # Boss 2 (GDD: x3)
const ZERO_DAY_RAM_PENALTY := 1  # Boss Final

# --- Economia (GDD 5) ---
const WIN_REWARD := 9          # GDD: 5
const EFFICIENCY_PER_UPLOAD := 5
const INTEREST_STEP := 10
const INTEREST_CAP := 5
const RAM_UPGRADE_PRICE := 40   # GDD: 45
const REROLL_BASE := 3
const SHOP_HW_SLOTS := 3       # GDD não define

# --- Progressão (GDD 4) ---
const TARGETS := [1000, 1500, 2250, 4500, 9000, 18000, 36000, 72000, 144000, 288000]

const FIREWALLS := [
	"GATEKEEPER v1.0", "NEXUS-SEC", "CRYPT-WALL", "HALCYON IDS", "VANTA GRID",
	"CLOCKWORK", "OBSIDIAN NET", "MIRAGE-7", "CACHE WRAITH", "ZERO-DAY CORE",
]

const BOSSES := {
	2: {"name": "Firewall Criptografado", "desc": "A primeira carta da sequência custa +1 de RAM.", "mod": "encrypted"},
	5: {"name": "Trava de Clock", "desc": "O Clock Rate máximo nesta fase é travado em x9.", "mod": "clock_lock"},
	8: {"name": "Corrupção de Cache", "desc": "Você tem 1 Upload a menos.", "mod": "cache_corrupt"},
	9: {"name": "Protocolo Zero-Day", "desc": "-1 de RAM máxima e apenas 1 Descarte.", "mod": "zero_day"},  # GDD: a definir,
}

# --- Scripts (cartas) (GDD 6) ---
# Nota de balanceamento: os Dados dos Injetores estão em 2x os valores do GDD
# (Ping 50->100, Spam 200->400, DDOS 300->600). Com os valores originais e 5 de RAM,
# o máximo por Upload era 400, tornando a Fase 2 (1.500 em 3 Uploads) impossível.
const SCRIPTS := {
	"ping": {"name": "Ping", "cls": INJ, "ram": 1, "data": 100, "price": 5,
		"desc": "+100 Dados"},
	"spam": {"name": "Spam", "cls": INJ, "ram": 3, "data": 400, "price": 7,
		"desc": "+400 Dados"},
	"ddos": {"name": "DDOS", "cls": INJ, "ram": 5, "data": 600, "price": 8,
		"desc": "+600 Dados"},
	"repetidor": {"name": "Repetidor", "cls": OTI, "ram": 3, "mult": 3.0, "price": 6,
		"desc": "Vizinhos esq/dir da mesma classe: Clock x3"},
	# Reativação não reativa outro Operador (GDD: "reativa o Script anterior"),
	# para evitar cadeias exponenciais com a Expertise de Operadores.
	"reativacao": {"name": "Reativação", "cls": OPE, "ram": 2, "price": 11,
		"desc": "Reativa o Script anterior (não Operador)"},
}

const STARTING_DECK := [
	"ping", "ping", "ping", "ping",
	"spam", "spam", "spam",
	"ddos",
	"repetidor", "repetidor",
	"reativacao", "reativacao",
]

# --- Hardware (passivas) (GDD 6) ---
# GDD: 25-30 Tokens. Reduzido para 15-20: com renda de ~10-15 por nó, 25-30 travava a progressão.
const HARDWARE := {
	"exp_inj": {"name": "Expertise: Injetores", "price": 18, "desc": "Scripts [INJETOR] se ativam 2x."},
	"exp_oti": {"name": "Expertise: Otimizadores", "price": 20, "desc": "Scripts [OTIMIZADOR] se ativam 2x."},
	"exp_ope": {"name": "Expertise: Operadores", "price": 20, "desc": "Scripts [OPERADOR] se ativam 2x."},
	"mem_ram": {"name": "Memória RAM", "price": 18, "desc": "+3 de RAM máxima."},
	"cache": {"name": "Cache", "price": 15, "desc": "+2 no tamanho da mão."},
	"proxy": {"name": "Proxy Externo", "price": 20, "desc": "+1 Upload extra por fase."},
}

const EXPERTISE_BY_CLASS := {INJ: "exp_inj", OTI: "exp_oti", OPE: "exp_ope"}
const CLASS_ORDER := {INJ: 0, OTI: 1, OPE: 2}

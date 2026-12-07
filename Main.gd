extends Control

@onready var barra_vida = $"Barra de Vida Boss/ProgressBar"
@onready var label_ram = $LabelRAM
@onready var mao_jogador = $"Mão do Jogador"
@onready var label_tentativas = $LabelTentativas # Referência ao novo texto

var cena_carta = preload("res://Card.tscn")
var deck : Array = []

# Variáveis de Controlo de Turno
var tentativas_restantes : int = 5
var limite_cartas_mao : int = 5

func _ready():
	construir_deck_inicial()
	deck.shuffle()
	
	comprar_cartas(limite_cartas_mao)
	atualizar_ui_ram()
	atualizar_ui_tentativas()

func construir_deck_inicial():
	for i in range(3):
		deck.append({"nome": "Ping", "ram": 1, "dados": 50, "tipo": "Injetor"})
		deck.append({"nome": "Spam", "ram": 3, "dados": 200, "tipo": "Injetor"})
		deck.append({"nome": "DDOS", "ram": 5, "dados": 300, "tipo": "Injetor"})
		deck.append({"nome": "Repetidor", "ram": 3, "dados": 0, "tipo": "Otimizador"})
		deck.append({"nome": "Reativacao", "ram": 2, "dados": 0, "tipo": "Operador"})

func comprar_cartas(quantidade: int):
	for i in range(quantidade):
		if deck.is_empty():
			print("SISTEMA: O BARALHO FICOU VAZIO!")
			break
			
		var dados = deck.pop_front()
		var nova_carta = cena_carta.instantiate()
		
		nova_carta.card_name = dados["nome"]
		nova_carta.ram_cost = dados["ram"]
		nova_carta.dados_bonus = dados["dados"]
		nova_carta.tipo_script = dados["tipo"]
		
		mao_jogador.add_child(nova_carta)

func atualizar_ui_ram():
	label_ram.text = "RAM DISPONÍVEL: " + str(GameManager.current_ram) + " / " + str(GameManager.max_ram)

func atualizar_ui_tentativas():
	label_tentativas.text = "UPLOADS RESTANTES: " + str(tentativas_restantes)

func _on_executar_pressed():
	# 1. BLOQUEADOR DE TENTATIVAS
	if tentativas_restantes <= 0:
		print("SISTEMA: ACESSO NEGADO. LIMITE DE UPLOADS ATINGIDO!")
		return
		
	var fila = $"Fila de Execucao"
	var cartas = fila.get_children()
	
	if cartas.is_empty():
		return 
	
	print("\n--- INICIANDO NOVO UPLOAD ---")
	
	# Consome uma tentativa e atualiza a interface
	tentativas_restantes -= 1
	atualizar_ui_tentativas()
	
	var contexto = {
		"dados": 0,
		"clock": 1.0,
		"fila": cartas,
		"index": 0
	}
	
	for i in range(cartas.size()):
		contexto["index"] = i
		var carta = cartas[i]
		carta.aplicar_efeito(contexto)
		
	var pontuacao_final = contexto["dados"] * contexto["clock"]
	print("PONTUACÃO DO UPLOAD: ", pontuacao_final, " PTS!")
	
	barra_vida.value -= pontuacao_final
	print("Integridade do Firewall: ", barra_vida.value)
	
	for carta in cartas:
		carta.queue_free()
		
	# === RENOVAÇÃO DO TURNO ===
	GameManager.current_ram = GameManager.max_ram
	atualizar_ui_ram()
	
	# === RECOMPRA AUTOMÁTICA ===
	# Conta quantas cartas sobraram na mão do jogador
	var quantidade_atual_na_mao = mao_jogador.get_child_count()
	
	# Calcula quantas faltam para chegar a 5
	var cartas_a_comprar = limite_cartas_mao - quantidade_atual_na_mao
	
	if cartas_a_comprar > 0:
		print("Comprando ", cartas_a_comprar, " novas cartas...")
		comprar_cartas(cartas_a_comprar)

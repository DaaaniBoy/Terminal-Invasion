extends Control

@export var card_name : String = "Ping"
@export var ram_cost : int = 1
@export var dados_bonus : int = 50
@export var tipo_script : String = "Injetor"
var posicao_original_na_mao : int = 0

@onready var label_texto = $ColorRect/Label

func _ready():
	# Atualiza o texto visual com as propriedades da carta
	label_texto.text = card_name + "\nRAM: " + str(ram_cost)
	print("Carta carregada: ", card_name, " | Custo: ", ram_cost)

func _on_button_pressed():
	# CASCATA 1: Indo para a Fila
	if get_parent().name == "Mão do Jogador":
		if GameManager.current_ram >= ram_cost:
			GameManager.current_ram -= ram_cost
			
			# Salva o "número da cadeira" antes de sair
			posicao_original_na_mao = get_index()
			
			var fila = get_tree().current_scene.get_node("Fila de Execucao")
			reparent(fila)
			get_tree().current_scene.atualizar_ui_ram()
		else:
			print("SISTEMA: RAM INSUFICIENTE PARA ESTE SCRIPT!")
			
	# CASCATA 2: Desfazendo a jogada (Voltando para a Mão)
	elif get_parent().name == "Fila de Execucao":
		GameManager.current_ram += ram_cost
		
		var mao = get_tree().current_scene.get_node("Mão do Jogador")
		reparent(mao)
		
		# Exige a cadeira antiga de volta!
		mao.move_child(self, posicao_original_na_mao)
		
		get_tree().current_scene.atualizar_ui_ram()

# Esta função é chamada pela Mesa. O 'contexto' traz os dados, o clock, a fila inteira e a posição da carta.
func aplicar_efeito(contexto: Dictionary):
	var cartas = contexto["fila"]
	var i = contexto["index"]
	
	# 1. Regra Universal para Injetores
	if tipo_script == "Injetor":
		contexto["dados"] += dados_bonus
		
	# 2. Efeitos Específicos por Nome (Muito fácil de adicionar novas cartas aqui!)
	match card_name:
		"Repetidor":
			if i > 0 and i < cartas.size() - 1:
				var esq = cartas[i - 1]
				var dir = cartas[i + 1]
				if esq.tipo_script == dir.tipo_script:
					contexto["clock"] *= 3.0
					print(">>> COMBO! Repetidor ativado: Clock x3!")
					
		"Reativacao":
			if i > 0:
				var esq = cartas[i - 1]
				if esq.tipo_script == "Injetor":
					contexto["dados"] += esq.dados_bonus
					print(">>> HACK! ", esq.card_name, " reativado: +", esq.dados_bonus)

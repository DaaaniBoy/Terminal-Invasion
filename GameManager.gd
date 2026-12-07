extends Node

# --- LIMITES DO SISTEMA ---
var max_ram : int = 5
var current_ram : int = 5
var max_uploads : int = 3
var current_uploads : int = 3

# --- COMBATE ATUAL ---
var base_dados : int = 0
var clock_rate : float = 1.0
var pontuacao_jogada : int = 0

# --- ECONOMIA ---
var tokens : int = 0

# Função simples para calcular a pontuação da jogada que definimos no GDD
func calcular_jogada():
	pontuacao_jogada = base_dados * clock_rate
	print("A jogada gerou: ", pontuacao_jogada, " pontos!")

class_name Specials
## Especiais descartáveis da loja, na ordem dos botões da fase. O jogador escolhe quando usar cada um.

const ALL := {
	"second_kick": {name = "Segundo chute", price = 120, effect = preload("res://scripts/specials/second_kick.gd"),
		icon = "res://assets/sprites/mechanics/hourglass.webp", description = "Quase para o tempo e deixa chutar de novo no ar."},
	"freeze": {name = "Congelar", price = 80, effect = preload("res://scripts/specials/freeze.gd"),
		icon = "res://assets/sprites/mechanics/snowflake.webp", description = "Para os obstáculos que se movem por 5 segundos."},
	"ghost": {name = "Fantasma", price = 150, effect = preload("res://scripts/specials/ghost.gd"),
		icon = "res://assets/sprites/mechanics/ghost_potion.webp", description = "A bola atravessa paredes e chão por um instante."},
	"slow_motion": {name = "Câmera lenta", price = 60, effect = preload("res://scripts/specials/slow_motion.gd"),
		icon = "res://assets/sprites/stopwatch.png", description = "Deixa tudo mais devagar por 5 segundos."},
	"long_aim": {name = "Mira longa", price = 50, effect = preload("res://scripts/specials/long_aim.gd"),
		icon = "res://assets/sprites/long_aim.png", description = "Mostra bem mais da trajetória do próximo chute."},
	"brake": {name = "Freio", price = 70, effect = preload("res://scripts/specials/brake.gd"),
		icon = "res://assets/sprites/brake.png", description = "A bola para no ar e cai reta."},
	"shield": {name = "Escudo", price = 130, effect = preload("res://scripts/specials/shield.gd"),
		icon = "res://assets/sprites/shield.png", description = "Protege a bola de uma batida em perigo."},
	"light_gravity": {name = "Gravidade leve", price = 70, effect = preload("res://scripts/specials/light_gravity.gd"),
		icon = "res://assets/sprites/mechanics/gravity.webp", description = "A bola cai mais devagar por 5 segundos."},
	"coin_magnet": {name = "Ímã de moedas", price = 90, effect = preload("res://scripts/specials/coin_magnet.gd"),
		icon = "res://assets/sprites/mechanics/magnet.webp", description = "Puxa as moedas próximas da bola por 6 segundos."},
}


static func icon(id: String) -> Texture2D:
	return load(ALL[id].icon)

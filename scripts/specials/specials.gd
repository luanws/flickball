class_name Specials
## Especiais descartáveis da loja, na ordem dos botões da fase. O jogador escolhe quando usar cada um.

const ALL := {
	"second_kick": {name = "Segundo chute", price = 120, effect = preload("res://scripts/specials/second_kick.gd"),
		icon = "res://assets/sprites/mechanics/hourglass.webp", description = "Quase para o tempo e deixa chutar de novo no ar.",
		details = "O tempo quase para por 4 segundos, e você puxa a bola de novo para dar outro chute no ar. Se usar antes do chute, ele fica guardado: toque na tela durante o voo para ativar."},
	"freeze": {name = "Congelar", price = 80, effect = preload("res://scripts/specials/freeze.gd"),
		icon = "res://assets/sprites/mechanics/snowflake.webp", description = "Para os obstáculos que se movem por 5 segundos.",
		details = "Serras, bichos e outros obstáculos que se movem ficam parados por 5 segundos. Se usar antes do chute, eles param na hora, mas o tempo só conta depois que a bola sai."},
	"ghost": {name = "Fantasma", price = 150, effect = preload("res://scripts/specials/ghost.gd"),
		icon = "res://assets/sprites/mechanics/ghost_potion.webp", description = "A bola atravessa paredes e chão por um instante.",
		details = "A bola atravessa paredes e chão por quase 1 segundo, mas os perigos ainda valem. Cuidado para não cair da fase! Se usar antes do chute, toque na tela durante o voo para ativar."},
	"slow_motion": {name = "Câmera lenta", price = 60, effect = preload("res://scripts/specials/slow_motion.gd"),
		icon = "res://assets/sprites/stopwatch.png", description = "Deixa tudo mais devagar por 5 segundos.",
		details = "A bola e a fase inteira ficam mais lentas por 5 segundos, para dar tempo de reagir. Se usar antes do chute, o tempo só conta depois que a bola sai."},
	"long_aim": {name = "Mira longa", price = 50, effect = preload("res://scripts/specials/long_aim.gd"),
		icon = "res://assets/sprites/long_aim.png", description = "Mostra bem mais da trajetória do próximo chute.",
		details = "A linha pontilhada mostra uma parte bem maior do caminho da bola, até a primeira parede. Use antes de chutar. Ela vale até o próximo chute."},
	"brake": {name = "Freio", price = 70, effect = preload("res://scripts/specials/brake.gd"),
		icon = "res://assets/sprites/brake.png", description = "A bola para no ar e cai reta.",
		details = "A bola para onde estiver no ar e cai reta. Se usar antes do chute, ele fica guardado: toque na tela durante o voo para frear."},
	"shield": {name = "Escudo", price = 130, effect = preload("res://scripts/specials/shield.gd"),
		icon = "res://assets/sprites/shield.png", description = "Protege a bola de uma batida em perigo.",
		details = "A bola aguenta uma batida em um perigo, e depois o escudo se quebra. Ele não protege quem sai do campo, é engolido ou afunda."},
	"light_gravity": {name = "Gravidade leve", price = 70, effect = preload("res://scripts/specials/light_gravity.gd"),
		icon = "res://assets/sprites/mechanics/gravity.webp", description = "A bola cai mais devagar por 5 segundos.",
		details = "A bola fica mais leve e cai mais devagar por 5 segundos, então vai mais longe. Se usar antes do chute, a mira já mostra o novo caminho."},
	"coin_magnet": {name = "Ímã de moedas", price = 90, effect = preload("res://scripts/specials/coin_magnet.gd"),
		icon = "res://assets/sprites/mechanics/magnet.webp", description = "Puxa as moedas próximas da bola por 6 segundos.",
		details = "As moedas próximas voam até a bola por 6 segundos, mesmo atrás de paredes. Se usar antes do chute, o tempo só conta depois que a bola sai."},
}


static func icon(id: String) -> Texture2D:
	return load(ALL[id].icon)

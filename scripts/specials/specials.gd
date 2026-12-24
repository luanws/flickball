class_name Specials
## Especiais descartáveis da loja, na ordem dos botões da fase. O jogador escolhe quando usar cada um.

const ALL := {
	"second_kick": {name = "Segundo chute", price = 120, effect = preload("res://scripts/specials/second_kick.gd"),
		icon = "res://assets/sprites/mechanics/hourglass.webp", description = "Quase para o tempo e deixa chutar de novo no ar."},
}


static func icon(id: String) -> Texture2D:
	return load(ALL[id].icon)

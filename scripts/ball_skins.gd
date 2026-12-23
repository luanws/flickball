class_name BallSkins
## Catálogo das bolas vendidas na loja. A primeira já vem com o jogador.

const DEFAULT := "classic"
const ALL := {
	"classic": {name = "Clássica", price = 0, texture = "res://assets/sprites/ball.png"},
	"brazil": {name = "Brasil", price = 150, texture = "res://assets/sprites/balls/brazil.png"},
	"argentina": {name = "Argentina", price = 150, texture = "res://assets/sprites/balls/argentina.png"},
	"germany": {name = "Alemanha", price = 200, texture = "res://assets/sprites/balls/germany.png"},
	"chile": {name = "Chile", price = 200, texture = "res://assets/sprites/balls/chile.png"},
	"cameroon": {name = "Camarões", price = 250, texture = "res://assets/sprites/balls/cameroon.png"},
	"algeria": {name = "Argélia", price = 250, texture = "res://assets/sprites/balls/algeria.png"},
	"gold": {name = "Dourada", price = 800, texture = "res://assets/sprites/balls/gold.png"},
}


static func texture(id: String) -> Texture2D:
	return load(ALL.get(id, ALL[DEFAULT]).texture)

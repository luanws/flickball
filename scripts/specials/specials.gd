class_name Specials
## Especiais descartáveis da loja, na ordem dos botões da fase. O jogador escolhe quando usar cada um.

const ALL := {}


static func icon(id: String) -> Texture2D:
	return load(ALL[id].icon)

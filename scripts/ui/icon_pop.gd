class_name IconPop
## O ícone cresce e volta ao tamanho normal, para chamar atenção para o número que mudou.

const SCALE := 1.25
const TIME := 0.35


static func play(icon: Control) -> void:
	icon.scale = Vector2.ONE * SCALE
	icon.create_tween().tween_property(icon, "scale", Vector2.ONE, TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

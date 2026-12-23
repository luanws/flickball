class_name StarRow
extends HBoxContainer
## Três estrelas de uma fase: as conquistadas aparecem acesas e as outras, apagadas.

const OFF_COLOR := Color(0.0, 0.0, 0.0, 0.3)
const POP_TIME := 0.35


## `earned` é a máscara de Progress.Star. A ordem dos filhos segue a do enum.
func show_stars(earned: int, animated := false) -> void:
	var tween := create_tween() if animated else null
	for i in get_child_count():
		var star: Control = get_child(i).get_node("Icon")
		if not earned & (1 << i):
			star.self_modulate = OFF_COLOR
		elif tween:
			star.pivot_offset = star.size / 2.0
			star.scale = Vector2.ZERO
			tween.tween_property(star, "scale", Vector2.ONE, POP_TIME) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

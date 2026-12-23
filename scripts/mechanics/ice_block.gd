extends Mechanic
## Bloco de gelo: tocar nele, com a bola em jogo, derrete o bloco.

const HINT := "Toque no gelo"
## Folga em volta do bloco para acertá-lo com o dedo.
const MARGIN := 25.0
const MELT_TIME := 0.25

var _body: StaticBody2D
var _sprite: Sprite2D
var _hint: Label
var _melted := false
var _melted_frame := -1
var _tween: Tween


func _build() -> void:
	_body = add_solid(box(size), false, Vector2.ZERO, 0.1)
	_sprite = add_sprite(info.sprite, size, _body)
	_hint = add_hint(HINT)
	_hint.visible = level() != null and same_kind()[0] == self


func _on_new_ball() -> void:
	if not _melted:
		return
	_melted = false
	_melted_frame = -1
	_tween.kill()
	_sprite.position = Vector2.ZERO
	_sprite.scale = size / _sprite.texture.get_size()
	_sprite.modulate.a = 1.0
	set_solid(_body, true)


func _pressed() -> void:
	if _melted or not _is_under_pointer():
		return
	# Com o dedo entre dois blocos, só o mais perto derrete.
	for other: Mechanic in same_kind():
		if other != self and other.is_pending() \
				and other.global_position.distance_to(pointer) < global_position.distance_to(pointer):
			return
	_melted = true
	_melted_frame = Engine.get_process_frames()
	for block: Mechanic in same_kind():
		block._hint.hide()
	set_solid(_body, false)
	if current_ball().holder == null:
		current_ball().sleeping = false
	use(THROW_SOUND, 2.2)
	_tween = create_tween().set_parallel()
	_tween.tween_property(_sprite, "scale:y", 0.0, MELT_TIME)
	_tween.tween_property(_sprite, "position:y", size.y / 2.0, MELT_TIME)
	_tween.tween_property(_sprite, "modulate:a", 0.0, MELT_TIME)


## Ainda está inteiro, ou derreteu neste mesmo toque.
func is_pending() -> bool:
	return not _melted or _melted_frame == Engine.get_process_frames()


func _is_under_pointer() -> bool:
	var distance := (pointer - global_position).abs() - size / 2.0
	return maxf(distance.x, distance.y) <= MARGIN

extends Mechanic
## Alvo: a bola atravessa os alvos na ordem dos números para abrir o gol. Errar a ordem apaga todos.

const HIT_TEXTURE := preload("res://assets/sprites/mechanics/target_hit.webp")

var lit := false

var _area: Area2D
var _sprite: Sprite2D
var _number: Label
var _inside := false


func _build() -> void:
	_area = add_zone(circle(size.x * 0.45))
	_sprite = add_sprite(info.sprite, size)
	_number = Label.new()
	_number.text = str(link)
	_number.size = size
	_number.position = -size / 2.0
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_number.add_theme_font_size_override(&"font_size", 46)
	_number.add_theme_constant_override(&"outline_size", 14)
	_number.add_theme_color_override(&"font_outline_color", Color(0.1, 0.1, 0.15))
	add_child(_number)
	if level():
		goal().lock(self)


func _on_new_ball() -> void:
	_inside = false
	set_lit(false)


func _step(_delta: float, ball: Ball) -> void:
	var inside := touches(_area, ball)
	var entered := inside and not _inside
	_inside = inside
	if not entered or lit:
		return
	var targets := _targets()
	if targets.any(func(other: Mechanic) -> bool: return not other.lit and other.link < link):
		for target in targets:
			target.set_lit(false)
		use(HIT_SOUND, 0.5)
		return
	set_lit(true)
	use(THROW_SOUND, 1.0 + 0.2 * link)


func set_lit(value: bool) -> void:
	lit = value
	_sprite.texture = HIT_TEXTURE if lit else load(SPRITES % info.sprite)
	if lit:
		squash(_sprite)
		goal().unlock(self)
	else:
		goal().lock(self)


func _targets() -> Array[Node]:
	return get_parent().get_children().filter(func(node: Node) -> bool:
		return node is Mechanic and node.info == info)

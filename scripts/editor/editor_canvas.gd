class_name EditorCanvas
extends Node2D
## Área de desenho do editor: mostra a fase com os objetos reais parados e, por cima,
## a grade, os percursos, a seleção e o que será colocado.

## Itens que toda fase tem. Os objetos são identificados pelo índice deles em LevelData.objects.
const BALL := -1
const GOAL := -2
const BALL_SIZE := Vector2(100.0, 100.0)
const GOAL_SIZE := Vector2(252.0, 262.0)

const SELECTION_COLOR := Color(1.0, 0.85, 0.1)
const PATH_COLOR := Color(1.0, 1.0, 1.0, 0.85)
const GRID_COLOR := Color(1.0, 1.0, 1.0, 0.35)
const BORDER_COLOR := Color(1.0, 1.0, 1.0, 0.8)
const HOVER_COLOR := Color(1.0, 1.0, 1.0, 0.35)

var data := LevelData.new()
var selection: Array[int] = []:
	set(value):
		selection = value
		_overlay.queue_redraw()
## Retângulo destacado sob o ponteiro ou arrastado na seleção. Sem área, nada aparece.
var highlight := Rect2():
	set(value):
		highlight = value
		_overlay.queue_redraw()

@onready var _background: Backdrop = $Background
@onready var _terrain: Terrain = $Terrain
@onready var _objects: Node2D = $Objects
@onready var _ball: Sprite2D = $Ball
@onready var _goal: Node2D = $Goal
@onready var _overlay: Node2D = $Overlay


func _ready() -> void:
	_ball.texture = BallSkins.texture(Progress.ball)
	_ball.scale = Vector2.ONE * Ball.RADIUS * 2.0 / _ball.texture.get_width()
	_overlay.draw.connect(_draw_overlay)


func refresh() -> void:
	_background.texture = load("res://assets/sprites/backgrounds/%s.webp" % data.background)
	_background.queue_redraw()
	_terrain.show_cells(data.terrain)
	_ball.position = data.ball
	_goal.position = data.goal
	for node in _objects.get_children():
		_objects.remove_child(node)
		node.queue_free()
	for object in data.objects:
		_objects.add_child(data.instantiate_object(object))
	_overlay.queue_redraw()


func position_of(id: int) -> Vector2:
	match id:
		BALL:
			return data.ball
		GOAL:
			return data.goal
	return Vector2(data.objects[id].x, data.objects[id].y)


func rect_of(id: int) -> Rect2:
	var size := GOAL_SIZE
	if id == BALL:
		size = BALL_SIZE
	elif id >= 0:
		size = LevelData.OBJECTS[data.objects[id].type].size
	return Rect2(position_of(id) - size / 2.0, size)


## Itens da fase, do que está por cima para o que está por baixo.
func ids() -> Array[int]:
	var result: Array[int] = [BALL]
	for i in range(data.objects.size() - 1, -1, -1):
		result.append(i)
	result.append(GOAL)
	return result


## Item sob o ponto, ou null.
func item_at(point: Vector2) -> Variant:
	for id in ids():
		if rect_of(id).has_point(point):
			return id
	return null


func items_in(area: Rect2) -> Array[int]:
	return ids().filter(func(id: int) -> bool: return area.intersects(rect_of(id)))


func _draw_overlay() -> void:
	var area := data.bounds()
	for column in range(1, data.columns):
		var x := area.position.x + column * LevelData.CELL
		_overlay.draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), GRID_COLOR, 1.5)
	for row in range(1, roundi(area.size.y / LevelData.CELL)):
		var y := area.position.y + row * LevelData.CELL
		_overlay.draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), GRID_COLOR, 1.5)
	_overlay.draw_rect(area, BORDER_COLOR, false, 5.0)
	for object in data.objects:
		if "range" in object:
			var path := LevelData.path_of(object)
			_overlay.draw_line(path[0], path[1], PATH_COLOR, 4.0, true)
			for end in path:
				_overlay.draw_circle(end, 9.0, PATH_COLOR, true, -1.0, true)
	for id in selection:
		_overlay.draw_rect(rect_of(id).grow(6.0), SELECTION_COLOR, false, 5.0)
	if highlight.has_area():
		_overlay.draw_rect(highlight, HOVER_COLOR)

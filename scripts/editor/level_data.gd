class_name LevelData
extends RefCounted
## Fase em JSON, tanto as do jogo quanto as criadas no editor. As posições estão em pixels do mundo e o terreno em células.

const VERSION := 1
const CELL := 100
const LEFT := -900.0
const MIN_COLUMNS := 18
const MAX_COLUMNS := 60
const TOP_ROW := -5
const BOTTOM_ROW := 4
const GROUND_ROW := 3
const MAX_ATTEMPTS := 9
const MAX_OBJECTS := 200
const MAX_NAME_LENGTH := 40
const MAX_RANGE := 1000.0
const MIN_SPEED := 20.0
const MAX_SPEED := 2000.0

const TERRAIN_KINDS: Array[String] = [Terrain.BLOCK, Terrain.RAMP_UP, Terrain.RAMP_DOWN]
const BACKGROUNDS := {
	"mountains": "Montanhas",
	"meadow": "Campo",
	"beach": "Praia",
	"grove": "Bosque",
	"village": "Vilarejo",
	"canyon": "Cânion",
	"blossom": "Cerejeiras",
	"savanna": "Savana",
	"autumn": "Outono",
	"stadium": "Estádio",
	"forest": "Floresta",
	"desert": "Deserto",
	"haunted": "Cemitério",
	"jungle": "Selva",
	"snow": "Neve",
	"city": "Cidade",
	"castle": "Castelo",
	"ruins": "Ruínas",
	"sunset": "Pôr do sol",
	"swamp": "Pântano",
	"neon_city": "Cidade à noite",
	"cave": "Caverna",
	"volcano": "Vulcão",
	"space": "Espaço",
}
## Objetos comuns a todos os mundos. Os que têm `range` se movem: percurso em pixels,
## velocidade em pixels por segundo e direção.
const BASIC_OBJECTS := {
	"crate": {name = "Caixa", scene = "res://scenes/objects/crate.tscn", size = Vector2(100, 100), grounded = true},
	"tnt": {name = "TNT", scene = "res://scenes/objects/tnt.tscn", size = Vector2(86, 124), grounded = true},
	"saw": {name = "Serra", scene = "res://scenes/objects/saw.tscn", size = Vector2(100, 100),
		range = 250.0, speed = 250.0, vertical = true},
	"skewer": {name = "Espeto", scene = "res://scenes/objects/skewer.tscn", size = Vector2(220, 70),
		range = 200.0, speed = 300.0, vertical = false},
	"small_skewer": {name = "Espeto pequeno", scene = "res://scenes/objects/small_skewer.tscn", size = Vector2(51, 107),
		range = 150.0, speed = 300.0, vertical = true},
	"coin_gold": {name = "Moeda de ouro", scene = "res://scenes/objects/coin_gold.tscn", size = Vector2(82, 82)},
	"coin_silver": {name = "Moeda de prata", scene = "res://scenes/objects/coin_silver.tscn", size = Vector2(82, 82)},
	"coin_bronze": {name = "Moeda de bronze", scene = "res://scenes/objects/coin_bronze.tscn", size = Vector2(82, 82)},
}

## Opções que um objeto pode ter, com os valores aceitos.
const NUMBER_OPTIONS := {
	"range": [0.0, MAX_RANGE],
	"speed": [MIN_SPEED, MAX_SPEED],
	"angle": [0.0, 359.0],
	"link": [1.0, 9.0],
}
const OPTIONS: Array[String] = ["range", "speed", "vertical", "angle", "link"]

## Tudo o que pode ser colocado na fase: os objetos comuns e as mecânicas dos mundos.
static var OBJECTS: Dictionary = BASIC_OBJECTS.merged(Mechanics.ALL)

var name := "Minha fase"
var background := "meadow"
## Vazio para usar o piso que combina com o cenário.
var ground := ""
var columns := MIN_COLUMNS
var attempts := 3
var ball := Vector2(-650.0, 250.0)
var goal := Vector2(700.0, 169.0)
## Célula (Vector2i) para tipo de terreno.
var terrain := {}
## Cada objeto tem `type`, `x`, `y` e as opções de OPTIONS que ele usa.
var objects: Array[Dictionary] = []


static func create_empty() -> LevelData:
	var data := LevelData.new()
	data.fill_ground(0)
	return data


## Lê o texto de uma fase. Devolve null se ele não for uma fase válida.
static func from_json(text: String) -> LevelData:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return null
	var source: Dictionary = json.data
	if not _is_number(source.get("version")) or int(source.version) > VERSION:
		return null
	if not _is_point(source.get("ball")) or not _is_point(source.get("goal")):
		return null
	if not source.get("terrain") is Array or not source.get("objects") is Array:
		return null
	var data := LevelData.new()
	data.name = str(source.get("name", data.name)).left(MAX_NAME_LENGTH)
	if source.get("background") in BACKGROUNDS:
		data.background = source.background
	if source.get("ground") in Terrain.GROUNDS:
		data.ground = source.ground
	if _is_number(source.get("columns")):
		data.columns = clampi(int(source.columns), MIN_COLUMNS, MAX_COLUMNS)
	if _is_number(source.get("attempts")):
		data.attempts = clampi(int(source.attempts), 1, MAX_ATTEMPTS)
	data.ball = data.clamp_point(Vector2(source.ball[0], source.ball[1]))
	data.goal = data.clamp_point(Vector2(source.goal[0], source.goal[1]))
	for entry: Variant in source.terrain:
		if entry is Array and entry.size() == 3 and _is_number(entry[0]) and _is_number(entry[1]) \
				and entry[2] in TERRAIN_KINDS:
			data.set_terrain(Vector2i(int(entry[0]), int(entry[1])), entry[2])
	for entry: Variant in source.objects:
		if entry is Dictionary and entry.get("type") in OBJECTS and _is_number(entry.get("x")) \
				and _is_number(entry.get("y")) and data.objects.size() < MAX_OBJECTS:
			data.objects.append(data._read_object(entry))
	return data


static func new_object(type: String, position: Vector2) -> Dictionary:
	var object := {type = type, x = position.x, y = position.y}
	for key in OPTIONS:
		if key in OBJECTS[type]:
			object[key] = OBJECTS[type][key]
	return object


func to_json() -> String:
	var cells := []
	for cell: Vector2i in terrain:
		cells.append([cell.x, cell.y, terrain[cell]])
	cells.sort()
	return JSON.stringify({
		version = VERSION, name = name, background = background, ground = ground, columns = columns, attempts = attempts,
		ball = [ball.x, ball.y], goal = [goal.x, goal.y], terrain = cells, objects = objects,
	})


## O mesmo conteúdo de to_json no formato dos arquivos de `levels`, com um objeto por linha.
func to_text() -> String:
	var source: Dictionary = _whole_numbers(JSON.parse_string(to_json()))
	var lines: PackedStringArray = []
	for key: String in ["version", "name", "background", "ground", "columns", "attempts", "ball", "goal"]:
		if key != "ground" or ground:
			lines.append("\t\"%s\": %s" % [key, _spaced(source[key])])
	lines.append("\t\"terrain\": %s" % JSON.stringify(source.terrain))
	var rows: PackedStringArray = []
	for object: Dictionary in source.objects:
		var fields: PackedStringArray = []
		for key: String in ["type", "x", "y"] + OPTIONS:
			if key in object:
				fields.append("\"%s\": %s" % [key, JSON.stringify(object[key])])
		rows.append("\t\t{%s}" % ", ".join(fields))
	lines.append("\t\"objects\": [\n%s\n\t]" % ",\n".join(rows) if rows else "\t\"objects\": []")
	return "{\n%s\n}\n" % ",\n".join(lines)


static func _spaced(value: Variant) -> String:
	if value is Array:
		return "[%s]" % ", ".join(value.map(func(item: Variant) -> String: return JSON.stringify(item)))
	return JSON.stringify(value)


## Troca 246.0 por 246, também dentro de listas e dicionários.
static func _whole_numbers(value: Variant) -> Variant:
	if value is float and value == roundf(value):
		return int(value)
	if value is Array:
		return value.map(_whole_numbers)
	if value is Dictionary:
		for key: Variant in value:
			value[key] = _whole_numbers(value[key])
	return value


func right() -> float:
	return LEFT + columns * CELL


## Área editável em pixels do mundo.
func bounds() -> Rect2:
	return Rect2(LEFT, TOP_ROW * CELL, columns * CELL, (BOTTOM_ROW - TOP_ROW + 1) * CELL)


func clamp_point(point: Vector2) -> Vector2:
	var area := bounds()
	return point.clamp(area.position, area.end)


func has_cell(cell: Vector2i) -> bool:
	return bounds().has_point(Vector2(cell * CELL) + Vector2.ONE * CELL / 2.0)


## Com `kind` vazio, apaga a célula.
func set_terrain(cell: Vector2i, kind: String) -> void:
	if kind.is_empty() or not has_cell(cell):
		terrain.erase(cell)
	else:
		terrain[cell] = kind


## Muda a largura. O que ficar de fora some, e a bola e o gol voltam para dentro.
func resize(new_columns: int) -> void:
	var old_columns := columns
	columns = clampi(new_columns, MIN_COLUMNS, MAX_COLUMNS)
	for cell: Vector2i in terrain.keys():
		if not has_cell(cell):
			terrain.erase(cell)
	objects.assign(objects.filter(func(object: Dictionary) -> bool: return object.x <= right()))
	ball.x = minf(ball.x, right() - CELL)
	goal.x = minf(goal.x, right() - 2 * CELL)
	fill_ground(old_columns)


## Preenche o chão a partir da coluna dada.
func fill_ground(from_column: int) -> void:
	for column in range(from_column, columns):
		for row in range(GROUND_ROW, BOTTOM_ROW + 1):
			set_terrain(Vector2i(int(LEFT) / CELL + column, row), Terrain.BLOCK)


func coin_count() -> int:
	return objects.filter(func(object: Dictionary) -> bool: return object.type.begins_with("coin_")).size()


## Explica por que a fase não pode ser jogada, ou devolve vazio se está tudo certo.
func problem() -> String:
	if terrain.has(cell_at(ball)):
		return "A bola está dentro do terreno."
	if ball.distance_to(goal) < 2 * CELL:
		return "A bola está perto demais do gol."
	return ""


static func cell_at(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).floor())


func background_texture() -> Texture2D:
	return load("res://assets/sprites/backgrounds/%s.webp" % background)


## A caixa tem o desenho do cenário. Os que não têm um próprio usam a de madeira.
func crate_texture() -> Texture2D:
	var path := "res://assets/sprites/crates/%s.webp" % background
	return load(path if ResourceLoader.exists(path) else "res://assets/sprites/crate.png")


func ground_id() -> String:
	return ground if ground else background


func instantiate_object(object: Dictionary) -> Node2D:
	if object.type in Mechanics.ALL:
		var mechanic := Mechanics.create(object)
		mechanic.position = Vector2(object.x, object.y)
		return mechanic
	var node: Node2D = load(OBJECTS[object.type].scene).instantiate()
	node.position = Vector2(object.x, object.y)
	if object.type == "crate":
		var sprite: Sprite2D = node.get_node("Sprite")
		sprite.texture = crate_texture()
		sprite.scale = BASIC_OBJECTS.crate.size / sprite.texture.get_size()
	if "range" in object:
		var direction := Vector2.DOWN if object.vertical else Vector2.RIGHT
		if object.type == "saw":
			node.travel = direction * object.range
			node.period = maxf(2.0 * object.range / object.speed, 0.1)
		else:
			node.axis = direction
			node.reach = maxf(object.range / 2.0, 0.1)
			node.speed = object.speed
	return node


## Trecho percorrido por um objeto que se move, ou alcance do que empurra.
static func path_of(object: Dictionary) -> PackedVector2Array:
	var info: Dictionary = OBJECTS[object.type]
	var start := Vector2(object.x, object.y)
	var direction := Vector2.DOWN if object.get("vertical", false) or info.get("hanging", false) else Vector2.RIGHT
	if info.get("script") in ["wind", "vent", "zipline"] and "angle" in object:
		direction = Vector2.from_angle(-deg_to_rad(object.angle))
	elif info.get("rises", false):
		direction = Vector2.UP
	elif object.type != "saw" and not info.get("from_start", false) and not info.get("hanging", false):
		start -= direction * object.range / 2.0
	return [start, start + direction * object.range]


func _read_object(entry: Dictionary) -> Dictionary:
	var object := new_object(entry.type, clamp_point(Vector2(entry.x, entry.y)))
	for key: String in NUMBER_OPTIONS:
		if key in object and _is_number(entry.get(key)):
			object[key] = clampf(entry[key], NUMBER_OPTIONS[key][0], NUMBER_OPTIONS[key][1])
			if key == "link":
				object[key] = int(object[key])
	if "vertical" in object and entry.get("vertical") is bool:
		object.vertical = entry.vertical
	return object


static func _is_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)


static func _is_point(value: Variant) -> bool:
	return value is Array and value.size() == 2 and _is_number(value[0]) and _is_number(value[1])

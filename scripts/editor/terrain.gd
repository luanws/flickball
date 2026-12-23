class_name Terrain
extends TileMapLayer
## Terreno das fases: recebe o tipo de cada célula e escolhe a peça do piso conforme os vizinhos.

const BLOCK := "#"
const RAMP_UP := "/"
const RAMP_DOWN := "\\"

## Cada cenário tem um piso com o próprio nome.
const GROUNDS := {
	"mountains": "Capim da serra",
	"meadow": "Grama florida",
	"beach": "Areia da praia",
	"grove": "Grama do bosque",
	"village": "Paralelepípedo",
	"canyon": "Barro",
	"blossom": "Pétalas",
	"savanna": "Capim seco",
	"autumn": "Folhas secas",
	"stadium": "Gramado",
	"forest": "Musgo",
	"desert": "Areia e arenito",
	"haunted": "Terra sombria",
	"jungle": "Mata",
	"snow": "Neve",
	"city": "Calçada",
	"castle": "Pedra",
	"ruins": "Pedra antiga",
	"sunset": "Grama ao entardecer",
	"swamp": "Lodo",
	"neon_city": "Metal e neon",
	"cave": "Cristal",
	"volcano": "Lava",
	"space": "Solo lunar",
}

## Peças na ordem das linhas da imagem do piso.
enum Tile { RAMP_UP, SURFACE, INSIDE, UNDER_RAMP_UP, RAMP_DOWN, UNDER_RAMP_DOWN }

## Medidas da imagem do piso, em pixels. A margem de cada peça continua o desenho dela, para não haver emendas.
const TILE_SIZE := 256
const MARGIN := 16
## O desenho só se repete a cada tantas células, na horizontal e na vertical.
const PERIOD := Vector2i(4, 2)
const FRICTION := 0.4
## Contorno das laterais e da parte de baixo, para o chão não se confundir com o fundo.
const OUTLINE_COLOR := Color(0.12, 0.07, 0.1, 0.5)
const OUTLINE_WIDTH := 10.0

static var _tile_set: TileSet
static var _tile_set_ground := ""

var _cells := {}


func show_cells(cells: Dictionary, ground: String) -> void:
	clear()
	_cells = cells
	queue_redraw()
	tile_set = _tile_set_for(ground)
	for cell: Vector2i in cells:
		set_cell(cell, 0, _atlas_cell(_tile_for(cells[cell], cells.get(cell + Vector2i.UP, "")), cell))


# O contorno sai por baixo das peças, então só aparece a parte que passa da borda delas.
func _draw() -> void:
	for cell: Vector2i in _cells:
		var kind: String = _cells[cell]
		var area := Rect2(cell * TILE_SIZE, Vector2.ONE * TILE_SIZE)
		if kind != RAMP_DOWN and _cells.get(cell + Vector2i.RIGHT, "") not in [BLOCK, RAMP_DOWN]:
			draw_rect(Rect2(area.end.x, area.position.y, OUTLINE_WIDTH, TILE_SIZE), OUTLINE_COLOR)
		if kind != RAMP_UP and _cells.get(cell + Vector2i.LEFT, "") not in [BLOCK, RAMP_UP]:
			draw_rect(Rect2(area.position.x - OUTLINE_WIDTH, area.position.y, OUTLINE_WIDTH, TILE_SIZE), OUTLINE_COLOR)
		if not _cells.has(cell + Vector2i.DOWN):
			draw_rect(Rect2(area.position.x, area.end.y, TILE_SIZE, OUTLINE_WIDTH), OUTLINE_COLOR)


## Peça mostrada na célula, ou -1 se ela está vazia.
func tile_at(cell: Vector2i) -> int:
	return get_cell_atlas_coords(cell).y / PERIOD.y if get_cell_source_id(cell) >= 0 else -1


static func texture_of(ground: String) -> Texture2D:
	return load("res://assets/tiles/%s.webp" % ground)


## Desenho de uma peça, para os botões do editor.
static func icon(ground: String, tile: Tile) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = texture_of(ground)
	texture.region = Rect2(_atlas_cell(tile, Vector2i.ZERO) * _atlas_step() + Vector2i.ONE * MARGIN, Vector2.ONE * TILE_SIZE)
	return texture


static func _tile_for(kind: String, above: String) -> Tile:
	match [kind, above]:
		[RAMP_UP, _]:
			return Tile.RAMP_UP
		[RAMP_DOWN, _]:
			return Tile.RAMP_DOWN
		[BLOCK, ""]:
			return Tile.SURFACE
		[BLOCK, RAMP_UP]:
			return Tile.UNDER_RAMP_UP
		[BLOCK, RAMP_DOWN]:
			return Tile.UNDER_RAMP_DOWN
	return Tile.INSIDE


static func _atlas_step() -> Vector2i:
	return Vector2i.ONE * (TILE_SIZE + 2 * MARGIN)


static func _atlas_cell(tile: Tile, cell: Vector2i) -> Vector2i:
	return Vector2i(posmod(cell.x, PERIOD.x), tile * PERIOD.y + posmod(cell.y, PERIOD.y))


# Guarda só o último piso usado, porque cada imagem é grande.
static func _tile_set_for(ground: String) -> TileSet:
	if _tile_set_ground != ground:
		_tile_set = _create_tile_set(texture_of(ground))
		_tile_set_ground = ground
	return _tile_set


static func _create_tile_set(texture: Texture2D) -> TileSet:
	var result := TileSet.new()
	result.tile_size = Vector2i.ONE * TILE_SIZE
	result.add_physics_layer()
	result.set_physics_layer_collision_layer(0, 1)
	result.set_physics_layer_collision_mask(0, 3)
	var material := PhysicsMaterial.new()
	material.friction = FRICTION
	result.set_physics_layer_physics_material(0, material)
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i.ONE * TILE_SIZE
	source.margins = Vector2i.ONE * MARGIN
	source.separation = Vector2i.ONE * 2 * MARGIN
	source.use_texture_padding = false
	result.add_source(source, 0)
	for tile: Tile in Tile.values():
		for x in PERIOD.x:
			for y in PERIOD.y:
				var atlas_cell := _atlas_cell(tile, Vector2i(x, y))
				source.create_tile(atlas_cell)
				var data := source.get_tile_data(atlas_cell, 0)
				data.add_collision_polygon(0)
				data.set_collision_polygon_points(0, 0, _shape_of(tile))
	return result


static func _shape_of(tile: Tile) -> PackedVector2Array:
	var half := TILE_SIZE / 2.0
	var top_left := Vector2(-half, -half)
	var top_right := Vector2(half, -half)
	var bottom_right := Vector2(half, half)
	var bottom_left := Vector2(-half, half)
	match tile:
		Tile.RAMP_UP:
			return [top_right, bottom_right, bottom_left]
		Tile.RAMP_DOWN:
			return [top_left, bottom_right, bottom_left]
	return [top_left, top_right, bottom_right, bottom_left]

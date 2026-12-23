class_name Terrain
extends TileMapLayer
## Terreno do editor: recebe o tipo de cada célula e escolhe a peça conforme os vizinhos.

const BLOCK := "#"
const RAMP_UP := "/"
const RAMP_DOWN := "\\"

## Fontes do grass_tileset.tres.
enum Tile { RAMP_UP, GRASS, DIRT, UNDER_RAMP_UP, RAMP_DOWN, UNDER_RAMP_DOWN }


func show_cells(cells: Dictionary) -> void:
	clear()
	for cell: Vector2i in cells:
		set_cell(cell, _tile_for(cells[cell], cells.get(cell + Vector2i.UP, "")), Vector2i.ZERO)


func _tile_for(kind: String, above: String) -> Tile:
	match [kind, above]:
		[RAMP_UP, _]:
			return Tile.RAMP_UP
		[RAMP_DOWN, _]:
			return Tile.RAMP_DOWN
		[BLOCK, ""]:
			return Tile.GRASS
		[BLOCK, RAMP_UP]:
			return Tile.UNDER_RAMP_UP
		[BLOCK, RAMP_DOWN]:
			return Tile.UNDER_RAMP_DOWN
	return Tile.DIRT

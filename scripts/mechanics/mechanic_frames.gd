class_name MechanicFrames
## Imagens de mecânicas com animação. Cada uma é uma tira de quadros lado a lado.
##
## `fill` é a parte do quadro que o desenho ocupa no primeiro quadro, e o resto é a
## sobra para os movimentos. Com `fps`, a animação se repete sozinha. Sem ele, a
## mecânica escolhe o quadro conforme o que está fazendo.

const COUNT := 4

const ALL := {
	"mole": {fill = Vector2(0.831, 0.989), fps = 6.0},
	"wave": {fill = Vector2(0.941, 0.988), fps = 6.0},
	"crab": {fill = Vector2(0.953, 0.974), fps = 9.0},
	"bee": {fill = Vector2(0.918, 0.985), fps = 18.0},
	"dust_swirl": {fill = Vector2(0.976, 0.964), fps = 8.0},
	"petal_wind": {fill = Vector2(0.957, 0.936), fps = 7.0},
	"elephant": {fill = Vector2(0.824, 0.991)},
	"buffalo": {fill = Vector2(0.991, 0.98), fps = 11.0},
	"keeper": {fill = Vector2(0.682, 0.99), fps = 5.0},
	"defender": {fill = Vector2(0.758, 0.992)},
	"beaver": {fill = Vector2(0.686, 0.952), fps = 7.0},
	"firefly": {fill = Vector2(0.897, 0.972), fps = 12.0},
	"ghost": {fill = Vector2(0.943, 0.949), fps = 5.0},
	"zombie_hand": {fill = Vector2(0.96, 0.987)},
	"tombstone": {fill = Vector2(0.974, 0.98), fps = 7.0},
	"plant": {fill = Vector2(0.939, 0.985)},
	"monkey": {fill = Vector2(0.941, 0.966)},
	"waterfall": {fill = Vector2(0.967, 0.99), fps = 9.0},
	"waterfall_top": {fill = Vector2(0.967, 1.0), fps = 9.0},
	"waterfall_base": {fill = Vector2(0.967, 1.0), fps = 9.0},
	"catapult": {fill = Vector2(0.762, 0.538)},
	"bat": {fill = Vector2(0.993, 0.797), fps = 11.0},
	"geyser": {fill = Vector2(0.992, 0.757), fps = 6.0},
	"lava": {fill = Vector2(1.0, 0.609), fps = 4.0},
	"quicksand": {fill = Vector2(0.993, 0.983), fps = 5.0},
	"giraffe_neck": {fill = Vector2(0.992, 0.893)},
	"eagle": {fill = Vector2(0.818, 0.694), fps = 9.0},
	"hedgehog": {fill = Vector2(0.936, 0.952), fps = 8.0},
	"jellyfish": {fill = Vector2(0.676, 0.748), fps = 5.0},
	"spider": {fill = Vector2(0.961, 0.854), fps = 8.0},
	"goose": {fill = Vector2(0.921, 0.712), fps = 10.0},
	"vulture": {fill = Vector2(0.773, 0.684), fps = 8.0},
	"tsetse": {fill = Vector2(0.801, 0.756), fps = 18.0},
	"drone": {fill = Vector2(0.99, 0.87), fps = 16.0},
	"owl": {fill = Vector2(0.802, 0.831), fps = 9.0},
	"skull": {fill = Vector2(0.891, 0.939), fps = 8.0},
	"macaw": {fill = Vector2(0.789, 0.719), fps = 11.0},
	"pigeon": {fill = Vector2(0.865, 0.717), fps = 11.0},
	"dark_eye": {fill = Vector2(0.982, 0.96), fps = 3.0},
	"ostrich": {fill = Vector2(0.95, 0.97)},
	"fireball": {fill = Vector2(0.9, 0.833), fps = 9.0},
}


## Tamanho do desenho no primeiro quadro, sem a sobra.
static func drawing_size(file: String) -> Vector2:
	var texture: Texture2D = load(Mechanic.SPRITES % file)
	return texture.get_size() / Vector2(COUNT, 1) * (ALL[file].fill as Vector2)


## Primeiro quadro sem a sobra, para ícones.
static func first(file: String) -> Texture2D:
	var texture: Texture2D = load(Mechanic.SPRITES % file)
	var drawing := drawing_size(file)
	var frame := texture.get_size() / Vector2(COUNT, 1)
	var icon := AtlasTexture.new()
	icon.atlas = texture
	icon.region = Rect2((frame - drawing) / 2.0, drawing)
	return icon

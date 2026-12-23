class_name BallTrails
## Catálogo dos rastros vendidos na loja, do mais barato para o mais caro. O primeiro já vem com o jogador.
## Os desenhos ficam em assets/shaders/ball_trail.gdshader.

const SHADER := preload("res://assets/shaders/ball_trail.gdshader")
const DEFAULT := "classic"
## Os desenhos, na ordem dos números usados no shader. `tapers` afina a ponta, `tip` é a opacidade dela
## e `gravity` puxa as faíscas para baixo (ou para cima, se for negativa).
const STYLES := {
	"beam": {tapers = true, tip = 0.0, gravity = 120.0},
	"wind": {tapers = false, tip = 0.0, gravity = 0.0},
	"smoke": {tapers = false, tip = 0.0, gravity = -160.0},
	"bubbles": {tapers = false, tip = 0.0, gravity = -200.0},
	"checker": {tapers = false, tip = 0.0, gravity = 120.0},
	"pixel": {tapers = false, tip = 0.6, gravity = 300.0},
	"confetti": {tapers = false, tip = 0.0, gravity = 260.0},
	"chevrons": {tapers = false, tip = 0.0, gravity = 0.0},
	"notes": {tapers = false, tip = 0.0, gravity = -120.0},
	"flowers": {tapers = false, tip = 0.0, gravity = 80.0},
	"paws": {tapers = false, tip = 0.0, gravity = 120.0},
	"snowflakes": {tapers = false, tip = 0.0, gravity = 60.0},
	"hearts": {tapers = false, tip = 0.0, gravity = -120.0},
	"stars": {tapers = false, tip = 0.0, gravity = 120.0},
	"ice": {tapers = false, tip = 0.3, gravity = 220.0},
	"helix": {tapers = false, tip = 0.0, gravity = 0.0},
	"stripes": {tapers = false, tip = 0.0, gravity = 120.0},
	"fire": {tapers = false, tip = 0.5, gravity = -260.0},
	"lightning": {tapers = false, tip = 0.1, gravity = 0.0},
	"galaxy": {tapers = false, tip = 0.0, gravity = 0.0},
}
## Cinco versões de cada desenho. `colors` vai da bola até a ponta. Em alguns desenhos, cada peça usa uma das cores.
const ALL := {
	"classic": {name = "Clássico", price = 0, style = "beam", colors = ["59f2ff", "1a99ff", "804dff", "e659ff"]},
	"beam_emerald": {name = "Esmeralda", price = 100, style = "beam", colors = ["b8ffd0", "2ee67a", "00a86b", "006b5c"]},
	"beam_ruby": {name = "Rubi", price = 100, style = "beam", colors = ["ffb3c0", "ff3355", "c4123f", "7a0a3c"]},
	"beam_sun": {name = "Solar", price = 100, style = "beam", colors = ["fff3a0", "ffc21a", "ff8a1f", "ff5a3c"]},
	"beam_amethyst": {name = "Ametista", price = 100, style = "beam", colors = ["f0c8ff", "c266ff", "8a33e6", "4d1f99"]},
	"wind": {name = "Vento", price = 100, style = "wind", colors = ["ffffff", "d6f1ff", "a8dcf5", "7fbfe0"]},
	"wind_pink": {name = "Brisa rosa", price = 100, style = "wind", colors = ["fff0f7", "ffb8dc", "ff8cc6", "e66bb0"]},
	"wind_leaf": {name = "Ventania", price = 100, style = "wind", colors = ["efffdb", "b5f06b", "74cc3d", "3f9e3a"]},
	"wind_sand": {name = "Areia", price = 100, style = "wind", colors = ["fff2cc", "f0cd84", "d6a452", "b07c35"]},
	"wind_storm": {name = "Tufão", price = 100, style = "wind", colors = ["c9d3e6", "7f90b3", "4d5c80", "2e3854"]},
	"smoke": {name = "Fumaça", price = 100, style = "smoke", colors = ["ffffff", "e0e3ed", "b3b8c7", "808594"]},
	"smoke_pink": {name = "Algodão-doce", price = 100, style = "smoke", colors = ["ffe3f3", "ffb3dd", "ff8fd0", "c9a3ff"]},
	"smoke_green": {name = "Gás tóxico", price = 100, style = "smoke", colors = ["eaff9e", "aee04a", "6fae2b", "3d7030"]},
	"smoke_blue": {name = "Névoa", price = 100, style = "smoke", colors = ["dff3ff", "9fd2fa", "6aa5e0", "4676b8"]},
	"smoke_soot": {name = "Fuligem", price = 100, style = "smoke", colors = ["6b6b75", "47474f", "2e2e36", "1c1c22"]},
	"bubbles": {name = "Bolhas", price = 100, style = "bubbles", colors = ["bff7ff", "73e0ff", "59bfff", "80bfff"]},
	"bubbles_gum": {name = "Chiclete", price = 100, style = "bubbles", colors = ["ffd1ea", "ff85c8", "ff5cb0", "ff8fd6"]},
	"bubbles_soda": {name = "Refrigerante", price = 100, style = "bubbles", colors = ["ffe0a8", "ffa83d", "f0791a", "c9560e"]},
	"bubbles_potion": {name = "Poção", price = 100, style = "bubbles", colors = ["e8c2ff", "b566ff", "8a3df0", "6426b8"]},
	"bubbles_slime": {name = "Gosma", price = 100, style = "bubbles", colors = ["e4ff9e", "a2ec3a", "5fc92a", "2f9438"]},
	"checker": {name = "Xadrez", price = 100, style = "checker", colors = ["ffffff", "1c1c22"]},
	"checker_red": {name = "Toalha", price = 100, style = "checker", colors = ["ffffff", "e0263a"]},
	"checker_bee": {name = "Abelha", price = 100, style = "checker", colors = ["ffcf1a", "2b2118"]},
	"checker_sky": {name = "Azulejo", price = 100, style = "checker", colors = ["ffffff", "2f7be0"]},
	"checker_neon": {name = "Neon", price = 100, style = "checker", colors = ["ff3dc8", "27e6f0"]},
	"pixel": {name = "Pixel", price = 125, style = "pixel", colors = ["d9ff4d", "4df259", "0dbf73", "007366"]},
	"pixel_lava": {name = "Lava 8 bits", price = 125, style = "pixel", colors = ["ffe34d", "ff8a1f", "e6361f", "80152b"]},
	"pixel_sea": {name = "Mar 8 bits", price = 125, style = "pixel", colors = ["a8fff5", "33c4ff", "2466e6", "202f99"]},
	"pixel_candy": {name = "Doce 8 bits", price = 125, style = "pixel", colors = ["fff0a8", "ff9ed8", "c27aff", "6fb7ff"]},
	"pixel_retro": {name = "Retrô", price = 125, style = "pixel", colors = ["f2f2f2", "b8b8c2", "777785", "3a3a47"]},
	"confetti": {name = "Confete", price = 125, style = "confetti", colors = ["ff4d5e", "ffd23d", "3dc96b", "3d9bff"]},
	"confetti_carnival": {name = "Carnaval", price = 125, style = "confetti", colors = ["ff2fa0", "ffb800", "00d1b8", "8a3dff"]},
	"confetti_gold": {name = "Ano-Novo", price = 125, style = "confetti", colors = ["ffd54a", "fff6d6", "d9a520", "c9ced9"]},
	"confetti_christmas": {name = "Natal", price = 125, style = "confetti", colors = ["e3273a", "1fa34a", "ffffff", "ffd24a"]},
	"confetti_june": {name = "Festa junina", price = 125, style = "confetti", colors = ["ff7a1f", "2f6be0", "ffe03d", "e0314a"]},
	"chevrons": {name = "Setas", price = 125, style = "chevrons", colors = ["ffffff", "8ce9ff", "2fb4ff", "1a6be6"]},
	"chevrons_turbo": {name = "Turbo", price = 125, style = "chevrons", colors = ["ffe0a0", "ff7a2f", "f02a2a", "99123a"]},
	"chevrons_radar": {name = "Radar", price = 125, style = "chevrons", colors = ["e6ffcc", "6bf56b", "1fbf5a", "0f7a4a"]},
	"chevrons_nitro": {name = "Nitro", price = 125, style = "chevrons", colors = ["ffd1ff", "e05cff", "8f33ff", "4a22c9"]},
	"chevrons_alert": {name = "Alerta", price = 125, style = "chevrons", colors = ["fff27a", "ffd000", "ffae00", "ff8800"]},
	"notes": {name = "Música", price = 125, style = "notes", colors = ["4d6bff", "3d52e0", "3340b8", "2b3494"]},
	"notes_jazz": {name = "Jazz", price = 125, style = "notes", colors = ["ffc64d", "e69a26", "b8741a", "8a5214"]},
	"notes_rock": {name = "Rock", price = 125, style = "notes", colors = ["ff3d3d", "d11f2e", "8f1428", "401020"]},
	"notes_samba": {name = "Samba", price = 125, style = "notes", colors = ["2fd668", "14b04f", "0c8a5a", "0c6b66"]},
	"notes_pop": {name = "Pop", price = 125, style = "notes", colors = ["ff5cc4", "e642e0", "a03df0", "5c4dff"]},
	"flowers": {name = "Margaridas", price = 150, style = "flowers", colors = ["ffffff", "fdf6ff", "f2e8fa", "ffc21a"]},
	"flowers_rose": {name = "Rosas", price = 150, style = "flowers", colors = ["ff5c7a", "f02f5c", "c91a4a", "ffe08a"]},
	"flowers_violet": {name = "Violetas", price = 150, style = "flowers", colors = ["b57aff", "9152f0", "6b36cc", "ffe14d"]},
	"flowers_sun": {name = "Girassóis", price = 150, style = "flowers", colors = ["ffd429", "ffba14", "f59a0a", "6b3d1a"]},
	"flowers_cherry": {name = "Cerejeira", price = 150, style = "flowers", colors = ["ffe0ec", "ffbdd6", "ff9cc2", "e6477e"]},
	"paws": {name = "Patinhas", price = 150, style = "paws", colors = ["7a5236", "8a6040", "9c7252", "b08a6a"]},
	"paws_cat": {name = "Gato", price = 150, style = "paws", colors = ["ff9ebb", "ff85a8", "f56b96", "e65c8a"]},
	"paws_fox": {name = "Raposa", price = 150, style = "paws", colors = ["ff8a33", "f0701a", "d95a10", "bf4a0c"]},
	"paws_dino": {name = "Dinossauro", price = 150, style = "paws", colors = ["6bd14a", "45b53d", "2a9440", "1a7340"]},
	"paws_yeti": {name = "Iéti", price = 150, style = "paws", colors = ["e8fbff", "b0e6ff", "7ac8f5", "55a3e0"]},
	"snowflakes": {name = "Flocos", price = 150, style = "snowflakes", colors = ["ffffff", "dcf5ff", "a8e0ff", "7abcf5"]},
	"snowflakes_blue": {name = "Nevasca", price = 150, style = "snowflakes", colors = ["8fd6ff", "4da8ff", "2b78e6", "2352b8"]},
	"snowflakes_mint": {name = "Geada", price = 150, style = "snowflakes", colors = ["d6fff2", "85f0d0", "45ccb0", "2a9e99"]},
	"snowflakes_pink": {name = "Neve rosa", price = 150, style = "snowflakes", colors = ["ffe0f2", "ffa8db", "f075c4", "c754b0"]},
	"snowflakes_gold": {name = "Neve dourada", price = 150, style = "snowflakes", colors = ["fff2b8", "ffd65c", "f0b02b", "c9861a"]},
	"hearts": {name = "Corações", price = 150, style = "hearts", colors = ["ff4066", "ff4d8c", "ff73bf", "ffa6e6"]},
	"hearts_passion": {name = "Paixão", price = 150, style = "hearts", colors = ["ff2436", "d90f33", "a30a38", "6b0a38"]},
	"hearts_jealous": {name = "Ciúme", price = 150, style = "hearts", colors = ["7ae645", "3dc945", "1fa35a", "147a5c"]},
	"hearts_friend": {name = "Amizade", price = 150, style = "hearts", colors = ["ffe04d", "ffc21f", "ffa312", "ff8a2b"]},
	"hearts_cold": {name = "Coração frio", price = 150, style = "hearts", colors = ["a8ecff", "5cc2ff", "3d8cf0", "3d5ccc"]},
	"stars": {name = "Estrelas", price = 200, style = "stars", colors = ["ffe552", "ffcc1f", "ffac14", "ff8a1f"]},
	"stars_blue": {name = "Estrela azul", price = 200, style = "stars", colors = ["c2f0ff", "5cc8ff", "2b8cff", "3355e0"]},
	"stars_pink": {name = "Pop star", price = 200, style = "stars", colors = ["ffc2ec", "ff70cc", "f03dab", "b52ea0"]},
	"stars_green": {name = "Estrela verde", price = 200, style = "stars", colors = ["d6ff9e", "7ce84d", "33bf52", "178a5a"]},
	"stars_nova": {name = "Supernova", price = 200, style = "stars", colors = ["ffffff", "ffb36b", "ff4d6b", "8f33cc"]},
	"ice": {name = "Gelo", price = 200, style = "ice", colors = ["d9faff", "8ce0ff", "59adfa", "4d80f2"]},
	"ice_rose": {name = "Quartzo rosa", price = 200, style = "ice", colors = ["ffe6f0", "ffabcd", "f278ad", "c4528f"]},
	"ice_topaz": {name = "Topázio", price = 200, style = "ice", colors = ["fff0b0", "ffcb47", "f09a1f", "bf6614"]},
	"ice_jade": {name = "Jade", price = 200, style = "ice", colors = ["d9ffe6", "7aebad", "33bf85", "148066"]},
	"ice_obsidian": {name = "Obsidiana", price = 200, style = "ice", colors = ["9a8cb8", "5c4d80", "382b57", "201a38"]},
	"helix": {name = "DNA", price = 200, style = "helix", colors = ["4dc3ff", "3d8cff", "ff5c8a", "ff3d6e"]},
	"helix_mutant": {name = "Mutante", price = 200, style = "helix", colors = ["b8ff3d", "5ce62e", "b04dff", "7a26e0"]},
	"helix_gold": {name = "Dupla dourada", price = 200, style = "helix", colors = ["ffe27a", "ffc02b", "fff5cc", "d99a1a"]},
	"helix_neon": {name = "Hélice neon", price = 200, style = "helix", colors = ["2bf5e6", "14c9f0", "ff4df0", "d62be0"]},
	"helix_fire": {name = "Hélice quente", price = 200, style = "helix", colors = ["ffd23d", "ffa51f", "ff4d2b", "d6202b"]},
	"rainbow": {name = "Arco-íris", price = 250, style = "stripes", colors = ["ff3340", "ff941a", "ffe633", "40d959", "3399ff", "a659f2"]},
	"stripes_brazil": {name = "Verde e amarelo", price = 250, style = "stripes", colors = ["009c3b", "009c3b", "ffdf00", "ffdf00", "0a3a9e", "0a3a9e"]},
	"stripes_italy": {name = "Tricolor", price = 250, style = "stripes", colors = ["0a9447", "ffffff", "d6283b"]},
	"stripes_sunset": {name = "Pôr do sol", price = 250, style = "stripes", colors = ["ffd84d", "ff9e42", "ff6452", "d94277", "8a3a94", "453385"]},
	"stripes_ocean": {name = "Ondas", price = 250, style = "stripes", colors = ["d6fbff", "7ae3f0", "33b8e0", "1f82cc", "1a52a6", "17307a"]},
	"fire": {name = "Fogo", price = 250, style = "fire", colors = ["ffd033", "ff730d", "f23305", "990d05"]},
	"fire_blue": {name = "Fogo azul", price = 250, style = "fire", colors = ["8cf0ff", "269eff", "1457f0", "1a2299"]},
	"fire_green": {name = "Fogo verde", price = 250, style = "fire", colors = ["e0ff5c", "5ce62b", "14a842", "0a5c42"]},
	"fire_purple": {name = "Fogo roxo", price = 250, style = "fire", colors = ["ffa6f5", "c94dff", "7a26e6", "401499"]},
	"fire_dark": {name = "Fogo sombrio", price = 250, style = "fire", colors = ["ff4040", "8c1030", "3d0a2b", "14080f"]},
	"lightning": {name = "Raio", price = 300, style = "lightning", colors = ["fff259", "ffd91a", "ffb30d", "ff8c0d"]},
	"lightning_blue": {name = "Raio azul", price = 300, style = "lightning", colors = ["a6f2ff", "40bfff", "2680ff", "334dff"]},
	"lightning_green": {name = "Raio verde", price = 300, style = "lightning", colors = ["d4ff8c", "66f233", "1fc94d", "14996b"]},
	"lightning_purple": {name = "Raio roxo", price = 300, style = "lightning", colors = ["f2b8ff", "c95cff", "9433ff", "5e26e0"]},
	"lightning_red": {name = "Raio vermelho", price = 300, style = "lightning", colors = ["ffb8a6", "ff4d40", "e61f33", "a6143d"]},
	"galaxy": {name = "Galáxia", price = 300, style = "galaxy", colors = ["8c4dff", "4d1fbf", "261480", "ff59cc"]},
	"galaxy_nebula": {name = "Nebulosa", price = 300, style = "galaxy", colors = ["ff6bb5", "b52b8c", "57196b", "ffb35c"]},
	"galaxy_milky": {name = "Via Láctea", price = 300, style = "galaxy", colors = ["5c8ae6", "2b4a9e", "14235c", "d1e3ff"]},
	"galaxy_aurora": {name = "Aurora", price = 300, style = "galaxy", colors = ["2bc9a3", "146b80", "0f2e57", "8cff8c"]},
	"galaxy_hole": {name = "Buraco negro", price = 300, style = "galaxy", colors = ["382b4d", "1c1429", "0a0812", "ff7a1f"]},
}


## Veste a linha com o rastro. Cada linha ganha o próprio material, porque o movimento é só dela.
static func apply(line: Line2D, id: String) -> void:
	var trail: Dictionary = ALL.get(id, ALL[DEFAULT])
	var style: Dictionary = STYLES[trail.style]
	var colors := _colors(trail)
	line.gradient = _gradient(PackedFloat32Array([0.0, 0.35, 0.7, 1.0]), PackedColorArray([
			colors[0], colors[1], Color(colors[mini(2, colors.size() - 1)], 0.9), Color(colors[-1], style.tip)]))
	line.width_curve = _taper() if style.tapers else null
	var palette := PackedVector3Array()
	for color in colors:
		palette.append(Vector3(color.r, color.g, color.b))
	palette.resize(6)
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"style", STYLES.keys().find(trail.style))
	material.set_shader_parameter(&"palette", palette)
	material.set_shader_parameter(&"color_count", colors.size())
	line.material = material


## Informa o caminho já andado e o comprimento atual, para o desenho ficar parado no mundo enquanto a bola passa.
static func move(line: Line2D, travelled: float, length: float) -> void:
	var material: ShaderMaterial = line.material
	material.set_shader_parameter(&"travelled", travelled / line.width)
	material.set_shader_parameter(&"aspect", length / line.width)


static func apply_sparks(sparks: CPUParticles2D, id: String) -> void:
	var trail: Dictionary = ALL.get(id, ALL[DEFAULT])
	var colors := _colors(trail)
	sparks.color_ramp = _gradient(PackedFloat32Array([0.0, 0.4, 1.0]), PackedColorArray([
			colors[0].lerp(Color.WHITE, 0.7), Color(colors[0], 0.9), Color(colors[-1], 0.0)]))
	sparks.gravity = Vector2(0.0, STYLES[trail.style].gravity)


static func _colors(trail: Dictionary) -> Array[Color]:
	var colors: Array[Color] = []
	for code: String in trail.colors:
		colors.append(Color(code))
	return colors


static func _gradient(offsets: PackedFloat32Array, colors: PackedColorArray) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = offsets
	gradient.colors = colors
	return gradient


static func _taper() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0), 0.0, -0.56)
	curve.add_point(Vector2(1.0, 0.0), -1.8, 0.0)
	return curve

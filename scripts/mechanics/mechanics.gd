class_name Mechanics
## Tabela das mecânicas, ao menos quatro para cada mundo na ordem das fases, mais o botão que abre portões.
##
## `world` é o cenário em que ela estreia, `script` o comportamento e `kind` a variante dele.
## `range`, `speed`, `vertical`, `angle` e `link` só aparecem em quem usa essas opções, com o
## valor inicial delas. Com `from_start`, o percurso sai da posição do objeto em vez de ficar
## centrado nela.

const ALL := {
	# Montanhas
	"loose_rock": {name = "Pedra solta", world = "mountains", script = "physical", kind = "rock", sprite = "loose_rock",
		size = Vector2(116, 116), grounded = true},
	"seesaw": {name = "Gangorra", world = "mountains", script = "physical", kind = "seesaw", sprite = "seesaw_plank",
		base_sprite = "seesaw_base", size = Vector2(360, 100), grounded = true},
	"echo_rock": {name = "Pedra do eco", world = "mountains", script = "bouncer", kind = "echo", sprite = "echo_rock",
		size = Vector2(130, 124), grounded = true},
	"zipline": {name = "Tirolesa", world = "mountains", script = "zipline", kind = "zipline", sprite = "zipline_pulley",
		size = Vector2(90, 120), range = 700.0, speed = 750.0, angle = 345.0},
	"eagle": {name = "Águia", world = "mountains", script = "patrol", kind = "patrol", sprite = "eagle",
		size = Vector2(140, 124), faces = true, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Campo
	"mushroom": {name = "Cogumelo", world = "meadow", script = "bouncer", kind = "mushroom", sprite = "mushroom",
		size = Vector2(170, 90), grounded = true, speed = 950.0, angle = 90.0},
	"mole": {name = "Toupeira", world = "meadow", script = "mover", kind = "mole", sprite = "mole",
		size = Vector2(100, 144), grounded = true, bounce = 0.9, mover = true},
	"windmill": {name = "Moinho", world = "meadow", script = "mover", kind = "windmill", sprite = "windmill_blades",
		size = Vector2(340, 334), speed = 90.0, mover = true},
	"balloon": {name = "Balão", world = "meadow", script = "balloon", kind = "balloon", sprite = "balloon",
		size = Vector2(105, 154), range = 500.0, speed = 260.0, rises = true},
	"hedgehog": {name = "Ouriço", world = "meadow", script = "patrol", kind = "patrol", sprite = "hedgehog",
		size = Vector2(122, 104), faces = true, range = 250.0, speed = 250.0, vertical = false,
		from_start = true, mover = true},
	# Praia
	"wave": {name = "Onda", world = "beach", script = "surface", kind = "wave", sprite = "wave",
		size = Vector2(230, 129), grounded = true, range = 500.0, speed = 300.0, mover = true},
	"parasol": {name = "Guarda-sol", world = "beach", script = "toggler", kind = "parasol", sprite = "parasol_open",
		size = Vector2(280, 248), grounded = true, on = 2.0, off = 1.4},
	"crab": {name = "Caranguejo", world = "beach", script = "carrier", kind = "crab", sprite = "crab",
		size = Vector2(150, 98), grounded = true, range = 400.0, speed = 260.0, angle = 60.0, toss = 750.0, mover = true},
	"sand": {name = "Balde de areia", world = "beach", script = "sand", kind = "sand", sprite = "sand_bucket",
		size = Vector2(110, 110), range = 600.0},
	"jellyfish": {name = "Água-viva", world = "beach", script = "patrol", kind = "patrol", sprite = "jellyfish",
		size = Vector2(94, 94), sway = 30.0, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Bosque
	"web": {name = "Teia", world = "grove", script = "captor", kind = "web", sprite = "web",
		size = Vector2(180, 172), hold = 0.8},
	"log": {name = "Tronco oco", world = "grove", script = "captor", kind = "log", sprite = "log",
		size = Vector2(280, 116), hold = 0.35, speed = 900.0, angle = 0.0},
	"beehive": {name = "Colmeia", world = "grove", script = "hazards", kind = "beehive", sprite = "beehive",
		size = Vector2(110, 134)},
	"frog": {name = "Sapo", world = "grove", script = "frog", kind = "frog", sprite = "frog",
		size = Vector2(170, 128), grounded = true, speed = 1400.0, angle = 60.0},
	"spider": {name = "Aranha", world = "grove", script = "patrol", kind = "patrol", sprite = "spider",
		size = Vector2(140, 108), thread = true, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Vilarejo
	"clothesline": {name = "Varal", world = "village", script = "bouncer", kind = "line", sprite = "clothesline",
		size = Vector2(320, 111), angle = 90.0},
	"gate": {name = "Portão", world = "village", script = "gate", kind = "gate", sprite = "gate",
		size = Vector2(100, 300), grounded = true, link = 1},
	"key": {name = "Chave", world = "village", script = "key", kind = "key", sprite = "key", size = Vector2(66, 110)},
	"cart": {name = "Carroça", world = "village", script = "mover", kind = "cart", sprite = "cart",
		size = Vector2(260, 81), grounded = true, range = 400.0, speed = 420.0, from_start = true, mover = true},
	"goose": {name = "Ganso bravo", world = "village", script = "patrol", kind = "patrol", sprite = "goose",
		size = Vector2(146, 121), faces = true, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Cânion
	"bridge": {name = "Ponte frágil", world = "canyon", script = "breakable", kind = "bridge", sprite = "bridge",
		size = Vector2(300, 50)},
	"updraft": {name = "Corrente de ar", world = "canyon", script = "wind", kind = "updraft", flow_sprite = "dust_swirl",
		flow_alpha = 0.75, size = Vector2(150, 40), grounded = true, width = 170.0, force = 2100.0,
		range = 500.0, angle = 90.0, color = Color(1.0, 0.85, 0.6, 0.6)},
	"mine_cart": {name = "Carrinho de mina", world = "canyon", script = "carrier", kind = "mine_cart", sprite = "mine_cart",
		size = Vector2(150, 102), grounded = true, range = 600.0, speed = 600.0, angle = 50.0, toss = 900.0,
		from_start = true},
	"detonator": {name = "Dinamite", world = "canyon", script = "detonator", kind = "detonator", sprite = "dynamite",
		size = Vector2(92, 114), grounded = true, range = 300.0, speed = 1400.0, link = 1},
	"vulture": {name = "Urubu", world = "canyon", script = "patrol", kind = "patrol", sprite = "vulture",
		size = Vector2(142, 120), faces = true, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Cerejeiras
	"breeze": {name = "Brisa", world = "blossom", script = "wind", kind = "breeze", flow_sprite = "petal_wind",
		flow_alpha = 0.8, size = Vector2(150, 100), width = 260.0, force = 1500.0, turn = 1.6, range = 400.0,
		color = Color(1.0, 0.75, 0.85, 0.8)},
	"gong": {name = "Gongo", world = "blossom", script = "world", kind = "gong", sprite = "gong", size = Vector2(170, 149)},
	"hourglass": {name = "Ampulheta", world = "blossom", script = "hourglass", kind = "hourglass", sprite = "hourglass",
		size = Vector2(80, 110)},
	"paper_door": {name = "Porta de papel", world = "blossom", script = "breakable", kind = "paper", sprite = "paper_door",
		size = Vector2(80, 300), grounded = true},
	"shuriken": {name = "Shuriken", world = "blossom", script = "patrol", kind = "patrol", sprite = "shuriken",
		size = Vector2(108, 108), spin = 420.0, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Savana
	"elephant": {name = "Elefante", world = "savanna", script = "captor", kind = "elephant", sprite = "elephant",
		size = Vector2(300, 199), grounded = true, hold = 0.5, speed = 1100.0, angle = 60.0},
	"stampede": {name = "Estouro da manada", world = "savanna", script = "mover", kind = "stampede", sprite = "buffalo",
		size = Vector2(170, 98), grounded = true, range = 900.0, speed = 700.0, mover = true},
	"giraffe": {name = "Girafa", world = "savanna", script = "mover", kind = "giraffe", sprite = "giraffe_neck",
		size = Vector2(300, 320), grounded = true, mover = true},
	"tsetse": {name = "Mosca tsé-tsé", world = "savanna", script = "patrol", kind = "patrol", sprite = "tsetse",
		size = Vector2(122, 114), faces = true, sway = 35.0, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Outono
	"leaf_pile": {name = "Monte de folhas", world = "autumn", script = "surface", kind = "leaves", sprite = "leaf_pile",
		size = Vector2(260, 92), grounded = true},
	"leaf_whirl": {name = "Redemoinho", world = "autumn", script = "captor", kind = "whirl", sprite = "leaf_whirl",
		size = Vector2(190, 174), hold = 0.7, speed = 1000.0, angle = 45.0},
	"dry_branch": {name = "Galho seco", world = "autumn", script = "breakable", kind = "branch", sprite = "dry_branch",
		size = Vector2(320, 79)},
	"burr": {name = "Castanha espinhosa", world = "autumn", script = "patrol", kind = "patrol", sprite = "burr",
		size = Vector2(112, 112), spin = 120.0, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Estádio
	"keeper": {name = "Goleiro", world = "stadium", script = "mover", kind = "keeper", sprite = "keeper",
		size = Vector2(92, 170), grounded = true, bounce = 0.7, range = 200.0, speed = 200.0, vertical = false, mover = true},
	"barrier": {name = "Barreira", world = "stadium", script = "mover", kind = "barrier", sprite = "defender",
		size = Vector2(170, 180), grounded = true, bounce = 0.5, range = 130.0, mover = true},
	"target": {name = "Alvo", world = "stadium", script = "target", kind = "target", sprite = "target",
		size = Vector2(110, 110), link = 1},
	"goal_rail": {name = "Trave móvel", world = "stadium", script = "world", kind = "goal_rail", sprite = "",
		icon = "res://assets/sprites/goal.png", size = Vector2(120, 60), range = 250.0, speed = 180.0, vertical = true, mover = true},
	"drone": {name = "Drone de filmagem", world = "stadium", script = "patrol", kind = "patrol", sprite = "drone",
		size = Vector2(160, 92), sway = 12.0, range = 250.0, speed = 250.0, vertical = false,
		from_start = true, mover = true},
	# Floresta
	"vine": {name = "Cipó", world = "forest", script = "vine", kind = "vine", sprite = "vine",
		size = Vector2(60, 60), range = 350.0, speed = 900.0, hanging = true},
	"beaver": {name = "Castor", world = "forest", script = "toggler", kind = "beaver", sprite = "beaver",
		size = Vector2(190, 230), grounded = true},
	"fireflies": {name = "Vaga-lumes", world = "forest", script = "toggler", kind = "fireflies", sprite = "glow_platform",
		size = Vector2(230, 60)},
	"owl": {name = "Coruja", world = "forest", script = "patrol", kind = "patrol", sprite = "owl",
		size = Vector2(150, 112), range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Deserto
	"quicksand": {name = "Areia movediça", world = "desert", script = "surface", kind = "quicksand", sprite = "quicksand",
		size = Vector2(300, 100), grounded = true},
	"mirage": {name = "Miragem", world = "desert", script = "world", kind = "mirage", sprite = "",
		icon = "res://assets/sprites/goal.png", size = Vector2(252, 262), grounded = true},
	"cactus": {name = "Cacto", world = "desert", script = "captor", kind = "cactus", sprite = "cactus",
		size = Vector2(120, 119), hold = 0.0},
	"tumbleweed": {name = "Arbusto seco", world = "desert", script = "patrol", kind = "patrol", sprite = "tumbleweed",
		size = Vector2(116, 116), spin = 220.0, hop = 50.0, range = 250.0, speed = 250.0, vertical = false,
		from_start = true, mover = true},
	# Cemitério
	"ghost": {name = "Fantasma", world = "haunted", script = "toggler", kind = "ghost", sprite = "ghost",
		size = Vector2(160, 128), on = 1.5, off = 1.4},
	"zombie_hand": {name = "Mão de zumbi", world = "haunted", script = "captor", kind = "zombie", sprite = "zombie_hand",
		size = Vector2(120, 144), grounded = true, hold = 0.9},
	"tombstone": {name = "Lápides gêmeas", world = "haunted", script = "portal", kind = "tombstone", sprite = "tombstone",
		size = Vector2(150, 160), grounded = true, link = 1},
	"skull": {name = "Caveira flamejante", world = "haunted", script = "patrol", kind = "patrol", sprite = "skull",
		size = Vector2(122, 122), sway = 25.0, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Selva
	"plant": {name = "Planta carnívora", world = "jungle", script = "captor", kind = "plant", sprite = "plant",
		size = Vector2(170, 188), grounded = true, hold = 0.5},
	"monkey": {name = "Macaco", world = "jungle", script = "captor", kind = "monkey", sprite = "monkey",
		size = Vector2(150, 163), hold = 0.35, range = 300.0, speed = 250.0, vertical = false, angle = 60.0, mover = true},
	"waterfall": {name = "Cachoeira", world = "jungle", script = "wind", kind = "waterfall", flow_sprite = "waterfall",
		flow_alpha = 0.8, size = Vector2(150, 40), width = 160.0, force = 2600.0, range = 500.0, angle = 270.0,
		color = Color(0.85, 0.95, 1.0, 0.8)},
	"macaw": {name = "Arara brava", world = "jungle", script = "patrol", kind = "patrol", sprite = "macaw",
		size = Vector2(140, 120), faces = true, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Neve
	"ice": {name = "Gelo", world = "snow", script = "surface", kind = "ice", sprite = "ice",
		size = Vector2(300, 50), grounded = true},
	"snow_patch": {name = "Bola de neve", world = "snow", script = "surface", kind = "snow", sprite = "snow_patch",
		size = Vector2(360, 60), grounded = true},
	"stalactite": {name = "Estalactite", world = "snow", script = "hazards", kind = "stalactite", sprite = "stalactite",
		size = Vector2(80, 150), range = 500.0, from_start = true, vertical = true, mover = true},
	"snowflake": {name = "Floco cortante", world = "snow", script = "patrol", kind = "patrol", sprite = "snowflake",
		size = Vector2(116, 116), spin = 160.0, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Cidade
	"traffic_light": {name = "Semáforo", world = "city", script = "toggler", kind = "traffic", sprite = "barrier",
		size = Vector2(44, 260), grounded = true, on = 1.8, off = 1.6},
	"elevator": {name = "Elevador", world = "city", script = "mover", kind = "elevator", sprite = "elevator",
		size = Vector2(240, 122), range = 350.0, speed = 200.0, vertical = true, mover = true},
	"spring": {name = "Mola", world = "city", script = "spring", kind = "spring", sprite = "spring",
		size = Vector2(150, 90), grounded = true, range = 500.0, speed = 1100.0, vertical = false, angle = 90.0,
		from_start = true},
	"hydrant": {name = "Hidrante", world = "city", script = "wind", kind = "hydrant", sprite = "hydrant",
		size = Vector2(80, 114), grounded = true, width = 120.0, force = 3200.0, on = 1.5, off = 1.0,
		range = 450.0, angle = 90.0, color = Color(0.55, 0.85, 1.0, 0.9)},
	"pigeon": {name = "Pombo", world = "city", script = "patrol", kind = "patrol", sprite = "pigeon",
		size = Vector2(134, 114), faces = true, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Castelo
	"catapult": {name = "Catapulta", world = "castle", script = "captor", kind = "catapult", sprite = "catapult",
		size = Vector2(220, 127), grounded = true, hold = 0.6, speed = 1300.0, angle = 50.0},
	"drawbridge": {name = "Ponte levadiça", world = "castle", script = "gate", kind = "drawbridge", sprite = "drawbridge",
		length = 320.0, size = Vector2(36, 320), grounded = true, link = 1},
	"cannon": {name = "Canhão", world = "castle", script = "cannon", kind = "cannon", sprite = "cannon_barrel",
		size = Vector2(190, 170), grounded = true, speed = 1300.0, angle = 60.0},
	"shield": {name = "Escudo", world = "castle", script = "world", kind = "shield", sprite = "shield",
		size = Vector2(38, 220), angle = 180.0},
	"mace": {name = "Maça de espinhos", world = "castle", script = "patrol", kind = "patrol", sprite = "mace",
		size = Vector2(114, 114), spin = -200.0, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Caverna
	"crystal": {name = "Cristal", world = "cave", script = "bouncer", kind = "crystal", sprite = "crystal",
		size = Vector2(120, 120), angle = 45.0},
	"darkness": {name = "Escuridão", world = "cave", script = "world", kind = "darkness", sprite = "lantern",
		size = Vector2(80, 109), range = 420.0},
	"bats": {name = "Morcegos", world = "cave", script = "bouncer", kind = "bats", sprite = "bat",
		size = Vector2(170, 130), range = 200.0, speed = 200.0, vertical = false, mover = true},
	"dark_eye": {name = "Olho das trevas", world = "cave", script = "patrol", kind = "patrol", sprite = "dark_eye",
		size = Vector2(116, 116), sway = 20.0, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Vulcão
	"geyser": {name = "Gêiser", world = "volcano", script = "wind", kind = "geyser", sprite = "geyser",
		size = Vector2(180, 65), grounded = true, width = 120.0, force = 9000.0, on = 1.0, off = 1.4,
		range = 500.0, speed = 1000.0, angle = 90.0, color = Color(1.0, 0.55, 0.15, 0.9)},
	"lava": {name = "Lava que sobe", world = "volcano", script = "hazards", kind = "lava", sprite = "lava",
		size = Vector2(200, 65), range = 350.0, speed = 80.0, rises = true},
	"hot_rock": {name = "Rocha quente", world = "volcano", script = "breakable", kind = "hot_rock", sprite = "hot_rock",
		size = Vector2(110, 110)},
	"fireball": {name = "Bola de fogo", world = "volcano", script = "patrol", kind = "patrol", sprite = "fireball",
		size = Vector2(124, 119), range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Espaço
	"gravity": {name = "Gravidade baixa", world = "space", script = "world", kind = "gravity", sprite = "gravity",
		size = Vector2(80, 82), range = 600.0},
	"planet": {name = "Planeta", world = "space", script = "world", kind = "planet", sprite = "planet",
		size = Vector2(150, 152), range = 600.0},
	"wormhole": {name = "Buraco de minhoca", world = "space", script = "portal", kind = "wormhole", sprite = "wormhole",
		size = Vector2(150, 151), link = 1},
	"asteroid": {name = "Asteroide", world = "space", script = "patrol", kind = "patrol", sprite = "asteroid",
		size = Vector2(114, 114), spin = 60.0, range = 250.0, speed = 250.0, vertical = true,
		from_start = true, mover = true},
	# Botão, usado pelo portão e pela ponte levadiça.
	"button": {name = "Botão", world = "village", script = "gate", kind = "button", sprite = "button",
		size = Vector2(110, 41), grounded = true, link = 1},
}


static func create(object: Dictionary) -> Mechanic:
	var info: Dictionary = ALL[object.type]
	var mechanic: Mechanic = load("res://scripts/mechanics/%s.gd" % info.script).new()
	mechanic.setup(object, info)
	return mechanic


static func of_world(world: String) -> Array:
	return ALL.keys().filter(func(id: String) -> bool: return ALL[id].world == world \
			or (id == "button" and world == "castle"))


static func icon(id: String) -> Texture2D:
	var info: Dictionary = ALL[id]
	if info.has("icon"):
		return load(info.icon)
	var file: String = info.get("sprite", info.get("flow_sprite", ""))
	return MechanicFrames.first(file) if file in MechanicFrames.ALL else load(Mechanic.SPRITES % file)

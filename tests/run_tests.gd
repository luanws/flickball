extends Node
## Testes de ponta a ponta: abrem as cenas reais e jogam com eventos de mouse.
##
## godot --headless --path . --fixed-fps 120 res://tests/run_tests.tscn
## Para rodar só alguns: ... res://tests/run_tests.tscn -- pause tnt

const FPS := 120
const MENU := "res://scenes/ui/menu.tscn"
const EDITOR := "res://scenes/editor/level_editor.tscn"
const LEVEL_SELECT := "res://scenes/ui/level_select.tscn"
const SOLUTIONS := "res://tests/solutions.json"
const LEVELS_PER_SCENERY := 10
const SHOP := "res://scenes/ui/shop.tscn"

var _failures := 0
var _checks := 0
## Chute vencedor de cada fase: graus, força, segundos de espera e, em algumas, as ações seguintes.
var _solutions: Array = JSON.parse_string(FileAccess.get_file_as_string(SOLUTIONS))


func _ready() -> void:
	var filters := OS.get_cmdline_user_args()
	# Nunca mexe no progresso real do jogador.
	Progress.save_path = "user://test_progress_%d.cfg" % OS.get_process_id()
	LevelFiles.folder = "user://test_levels_%d" % OS.get_process_id()
	# Os testes conferem o bloqueio das fases como no jogo exportado.
	Progress.all_levels_unlocked = false
	# Sai do papel de cena atual para sobreviver às trocas de cena.
	get_tree().current_scene = null
	await get_tree().process_frame
	var ran := 0
	for method in get_method_list():
		var test: String = method.name
		if not test.begins_with("test_"):
			continue
		if filters and not Array(filters).any(func(text: String) -> bool: return text in test):
			continue
		_reset_progress()
		var failures_before := _failures
		await call(test)
		ran += 1
		print("%s %s" % ["ok    " if _failures == failures_before else "FALHOU", test])
	_reset_progress()
	DirAccess.remove_absolute(LevelFiles.folder)
	print("%d testes, %d verificações, %d falhas" % [ran, _checks, _failures])
	get_tree().quit(1 if _failures or ran == 0 else 0)


func test_menu_leads_to_level_1() -> void:
	await _open(MENU)
	await _click_control("PlayButton")
	await _scene_change()
	_check(_scene().name == "LevelSelect", "Jogar abre a seleção de fases")
	var buttons := _scene().get_node("%Grid").get_children()
	_check(buttons.size() == LEVELS_PER_SCENERY, "cada mundo tem cinco fases")
	_check(not buttons[0].disabled, "a fase 1 começa desbloqueada")
	_check(buttons.slice(1).all(func(b: BaseButton) -> bool: return b.disabled), "as outras começam bloqueadas")
	await _click(buttons[0].get_global_rect().get_center())
	await _scene_change()
	_check(_scene().name == "Level" and _scene().number == 1, "o botão 1 abre a fase 1")


func test_menu_sound_toggle() -> void:
	await _open(MENU)
	await _seconds(0.6)
	await _click_control("Toolbar/Buttons/SoundButton")
	_check(not Progress.sound_enabled and AudioServer.is_bus_mute(0), "o botão silencia o jogo")
	await _click_control("Toolbar/Buttons/SoundButton")
	_check(Progress.sound_enabled and not AudioServer.is_bus_mute(0), "o botão religa o som")


func test_settings_volumes() -> void:
	await _open(MENU)
	await _click_control("Toolbar/Buttons/SettingsButton")
	var panel: Control = _scene().get_node("SettingsPanel")
	_check(panel.visible, "a engrenagem abre as configurações")
	await _seconds(0.4)
	for bus: String in ["Master", "Music", "Effects"]:
		var index := AudioServer.get_bus_index(bus)
		_check(is_equal_approx(AudioServer.get_bus_volume_linear(index), 1.0), "%s começa no máximo" % bus)
		await _click_control("SettingsPanel/Panel/Rows/%sSlider" % bus)
		_check(is_equal_approx(Progress.volume(bus), 0.5), "clicar no meio salva %s em 50%%" % bus)
		_check(is_equal_approx(AudioServer.get_bus_volume_linear(index), 0.5), "%s toca na metade" % bus)
	_check(Audio._music.bus == &"Music" and Audio._effects[0].bus == &"Effects", "música e efeitos têm canais próprios")
	Progress.sound_enabled = false
	Audio.apply_sound_setting()
	var music := AudioServer.get_bus_index(&"Music")
	panel.get_node("%MusicSlider").value = 0
	_check(AudioServer.is_bus_mute(music) and not AudioServer.is_bus_mute(0), "zero silencia só a música e sai do mudo")
	Progress.reload()
	_check(is_zero_approx(Progress.volume(&"Music")), "o volume fica salvo")
	_press_escape()
	_check(not panel.visible and _scene().scene_file_path == MENU, "Esc fecha só as configurações")
	await _click_control("Toolbar/Buttons/SettingsButton")
	await _click_control("SettingsPanel/Panel/CloseButton")
	_check(not panel.visible, "Fechar fecha as configurações")


func test_menu_fullscreen_button() -> void:
	await _open(MENU)
	await _seconds(0.6)
	var button: TintButton = _scene().get_node("%FullscreenButton")
	_check(button.pressed.is_connected(_scene()._on_fullscreen_pressed), "o botão está ligado à tela cheia")
	await _click_control("Toolbar/Buttons/FullscreenButton")
	_check(_scene().scene_file_path == MENU and button.texture_normal != null, "o botão mantém o menu aberto")


func test_info_panel() -> void:
	await _open(MENU)
	await _seconds(0.6)
	await _click_control("Toolbar/Buttons/InfoButton")
	var panel: Control = _scene().get_node("InfoPanel")
	_check(panel.visible, "o ícone de informações abre o painel")
	await _click_control("InfoPanel/Panel/CloseButton")
	_check(not panel.visible, "Fechar fecha o painel")


func test_back_navigation() -> void:
	await _open(LEVEL_SELECT)
	var place: Rect2 = _scene().get_node("BackButton").get_global_rect()
	await _click_control("BackButton")
	await _scene_change()
	_check(_scene().name == "Menu", "o botão volta para o menu")
	await _open(SHOP)
	_check(_scene().get_node("BackButton").get_global_rect() == place, "o botão fica no mesmo lugar na loja")
	_press_escape()
	await _scene_change()
	_check(_scene().name == "LevelSelect", "Esc sai da loja")
	await _open_level(1)
	_press_escape()
	_check(get_tree().paused, "Esc pausa a fase")
	await _seconds(0.6)
	_press_escape()
	_check(not get_tree().paused, "Esc de novo continua")


func test_narrow_screen_shows_whole_level() -> void:
	var level := await _open_level(1)
	var window := get_window()
	var old_size := window.size
	window.size = Vector2i(1024, 768)
	await _seconds(0.1)
	var to_screen := get_viewport().get_canvas_transform()
	var screen := get_viewport().get_visible_rect().grow(1.0)
	for point: Vector2 in [Vector2(level.limit_left, 499.0), Vector2(level.limit_right, 499.0)]:
		_check(screen.has_point(to_screen * point), "%s aparece em 4:3: %s em %s" % [point, to_screen * point, screen])
	window.size = old_size
	await _seconds(0.1)


func test_editor_places_and_undoes() -> void:
	await _open(MENU)
	await _click_control("EditorButton")
	await _scene_change()
	_check(_scene().name == "LevelEditor", "o menu abre o editor")
	var editor := _scene()
	editor._select_tool("saw")
	await _click(_editor_point(Vector2(10, -110)))
	_check(editor.data.objects.size() == 1, "clicar coloca a serra")
	_check(Vector2(editor.data.objects[0].x, editor.data.objects[0].y) == Vector2(0, -100), "a serra encaixa na grade")
	editor._select_tool("block")
	_mouse_button(_editor_point(Vector2(-250, 50)), true)
	for x in range(-250, 100, 50):
		_mouse_motion(_editor_point(Vector2(x, 50)))
	_mouse_button(_editor_point(Vector2(50, 50)), false)
	var painted := range(-3, 1).all(func(x: int) -> bool: return editor.data.terrain.has(Vector2i(x, 0)))
	_check(painted, "arrastar pinta o terreno")
	_check(EditorSession.undo_history.size() == 3, "cada clique ou arrasto vira um passo do histórico")
	editor._undo()
	_check(not editor.data.terrain.has(Vector2i(0, 0)) and editor.data.objects.size() == 1, "desfazer tira só o terreno")
	editor._redo()
	_check(editor.data.terrain.has(Vector2i(0, 0)), "refazer devolve o terreno")
	_mouse_button(_editor_point(Vector2(0, -100)), true, MOUSE_BUTTON_RIGHT)
	_mouse_button(_editor_point(Vector2(0, -100)), false, MOUSE_BUTTON_RIGHT)
	_check(editor.data.objects.is_empty(), "o botão direito apaga")


func test_editor_changes_scenery() -> void:
	await _open(EDITOR)
	var option: OptionButton = _scene().get_node("%BackgroundOption")
	_check(option.item_count == LevelData.BACKGROUNDS.size(), "o editor oferece todos os cenários")
	for index in option.item_count:
		option.select(index)
		option.item_selected.emit(index)
		var data: LevelData = _scene().data
		_check(data.background == LevelData.BACKGROUNDS.keys()[index], "escolhe %s" % option.get_item_text(index))
		_check(_scene().get_node("Canvas/Background").texture == data.background_texture(), "mostra %s" % data.background)
	_scene()._undo()
	_check(_scene().data.background == LevelData.BACKGROUNDS.keys()[-2], "desfazer volta o cenário anterior")


func test_editor_changes_ground() -> void:
	await _open(EDITOR)
	var option: OptionButton = _scene().get_node("%GroundOption")
	var terrain: Terrain = _scene().get_node("Canvas/Terrain")
	var shown := func() -> Texture2D: return terrain.tile_set.get_source(0).texture
	_check(option.item_count == Terrain.GROUNDS.size() + 1, "o editor oferece todos os pisos")
	for scenery: String in LevelData.BACKGROUNDS:
		_scene()._edit_field(func() -> void: _scene().data.background = scenery)
		_check(scenery in Terrain.GROUNDS and shown.call() == Terrain.texture_of(scenery),
				"%s tem piso próprio" % scenery)
	for index in range(1, option.item_count):
		option.select(index)
		option.item_selected.emit(index)
		_check(shown.call() == Terrain.texture_of(Terrain.GROUNDS.keys()[index - 1]), "mostra o piso %s" % option.get_item_text(index))
	var copy := LevelData.from_json(_scene().data.to_json())
	_check(copy.ground == Terrain.GROUNDS.keys()[-1], "a fase salva guarda o piso")
	option.select(0)
	option.item_selected.emit(0)
	_check(_scene().data.ground.is_empty(), "o piso volta a seguir o cenário")


func test_editor_selection() -> void:
	await _open(EDITOR)
	var editor := _scene()
	editor._select_tool("crate")
	await _click(_editor_point(Vector2(0, 250)))
	editor._select_tool("skewer")
	await _click(_editor_point(Vector2(200, 0)))
	editor._select_tool("select")
	_mouse_button(_editor_point(Vector2(0, 250)), true)
	_mouse_motion(_editor_point(Vector2(100, 150)))
	_mouse_button(_editor_point(Vector2(100, 150)), false)
	_check(editor.data.objects[0].x == 100.0 and editor.data.objects[0].y == 150.0, "arrastar move a caixa")
	_check(not editor.get_node("%ObjectCard").visible, "a caixa não tem percurso")
	await _click(_editor_point(Vector2(200, 0)))
	_check(editor.get_node("%ObjectCard").visible, "o espeto mostra o percurso")
	editor.get_node("%RangeSpin").value = 400.0
	_check(editor.data.objects[1].range == 400.0, "o campo muda o percurso")
	_mouse_button(_editor_point(Vector2(-300, -300)), true)
	_mouse_motion(_editor_point(Vector2(400, 260)))
	_mouse_button(_editor_point(Vector2(400, 260)), false)
	_check(editor.get_node("Canvas").selection.size() == 2, "arrastar no vazio seleciona a área")
	editor._copy()
	editor._paste(Vector2(-300, -200))
	_check(editor.data.objects.size() == 4 and editor.data.objects[3].range == 400.0, "colar duplica com as opções")
	editor._delete_selection()
	_check(editor.data.objects.size() == 2, "apagar remove só o que foi colado")
	editor._canvas.selection = [EditorCanvas.BALL, EditorCanvas.GOAL] as Array[int]
	editor._delete_selection()
	_check(editor.data.objects.size() == 2, "a bola e o gol não podem ser apagados")


func test_editor_saves_plays_and_returns() -> void:
	await _open(EDITOR)
	var editor := _scene()
	editor._select_tool("coin_gold")
	await _click(_editor_point(Vector2(-300, 250)))
	editor.get_node("%NameEdit").text = "Fase de Teste"
	editor.get_node("%NameEdit").text_changed.emit("Fase de Teste")
	_check(EditorSession.has_unsaved_changes(), "editar deixa mudanças pendentes")
	await _click_control("Ui/Panel/Scroll/Cards/FileCard/Box/Buttons/SaveButton")
	_check(LevelFiles.list().size() == 1 and not EditorSession.has_unsaved_changes(), "Salvar grava a fase")
	var saved := LevelFiles.read(LevelFiles.list()[0])
	_check(saved.name == "Fase de Teste" and saved.to_json() == editor.data.to_json(), "o arquivo guarda a fase inteira")
	await _click_control("Ui/Panel/Scroll/Cards/FileCard/Box/Buttons/TestButton")
	await _scene_change()
	_check(_scene().name == "CustomLevel", "Testar abre a fase")
	await _seconds(0.8)
	var level := _scene() as Level
	await _kick(level, 0.0, 0.7)
	await _until(func() -> bool: return level.finished, 4.0)
	_check(level.finished and level.earned_stars == 7, "a fase criada pode ser vencida com três estrelas")
	_check(Progress.coins == 100 and Progress.total_stars() == 0, "fase criada não dá moedas nem estrelas")
	await _seconds(1.5)
	await _click_control("Hud/WinPanel/NextButton")
	await _scene_change()
	_check(_scene().name == "LevelEditor" and _scene().data.name == "Fase de Teste", "avançar volta ao editor com a fase")
	_scene()._new_level()
	_check(_scene().data.objects.is_empty(), "Nova começa do zero")
	_scene()._show_open_dialog()
	_scene()._open_selected()
	_check(_scene().data.objects.size() == 1, "Abrir recupera a fase salva")


func test_sceneries_are_4k() -> void:
	var backdrop := Backdrop.new()
	add_child(backdrop)
	for scenery: String in LevelData.BACKGROUNDS:
		var data := LevelData.new()
		data.background = scenery
		backdrop.texture = data.background_texture()
		_check(backdrop.texture.get_size() == Vector2(3840.0, 2160.0), "%s tem 3840x2160" % scenery)
		_check((backdrop.texture.get_size() * backdrop.scale).is_equal_approx(Backdrop.AREA), "%s ocupa a mesma área na fase" % scenery)
	backdrop.queue_free()


func test_editor_level_fills_wide_screens() -> void:
	EditorSession.open(LevelData.create_empty(), "")
	await _open(CustomLevel.EDITOR_SCENE.get_base_dir() + "/custom_level.tscn")
	var terrain: Terrain = _scene().get_node("Terrain")
	for column: int in [-21, -10, 9, 20]:
		_check(terrain.tile_at(Vector2i(column, LevelData.GROUND_ROW)) == Terrain.Tile.SURFACE,
				"o chão continua fora do campo na coluna %d" % column)


func test_level_data_rejects_bad_files() -> void:
	for text: String in ["", "oi", "[]", "{}", '{"version": 99, "ball": [0, 0], "goal": [1, 1], "terrain": [], "objects": []}',
			'{"version": 1, "ball": "x", "goal": [1, 1], "terrain": [], "objects": []}']:
		_check(LevelData.from_json(text) == null, "recusa %s" % text)
	var data := LevelData.from_json('{"version": 1, "ball": [0, 99999], "goal": [500, 169], "columns": 900, "terrain": [[0, 3, "#"], [1], 7],'
			+ '"objects": [{"type": "saw", "x": 0, "y": 0, "range": -5, "speed": 0}, {"type": "nada", "x": 0, "y": 0}, 3]}')
	_check(data != null and data.columns == LevelData.MAX_COLUMNS and data.ball.y <= 500.0, "traz valores exagerados para o limite")
	_check(data.terrain.size() == 1 and data.objects.size() == 1, "ignora itens desconhecidos")
	_check(data.objects[0].speed >= LevelData.MIN_SPEED, "a velocidade nunca é zero")


func test_shop_navigation() -> void:
	await _open(LEVEL_SELECT)
	await _click_control("ShopButton")
	await _scene_change()
	_check(_scene().name == "Shop", "Loja abre a loja")
	await _click_control("BackButton")
	await _scene_change()
	_check(_scene().name == "LevelSelect", "o botão volta para as fases")


func test_win_levels_1_to_25() -> void:
	await _win_levels(1, 25)


func test_win_levels_26_to_50() -> void:
	await _win_levels(26, 50)


func test_win_levels_51_to_75() -> void:
	await _win_levels(51, 75)


func test_win_levels_76_to_100() -> void:
	await _win_levels(76, 100)


func test_win_levels_101_to_125() -> void:
	await _win_levels(101, 125)


func test_win_levels_126_to_150() -> void:
	await _win_levels(126, 150)


func test_win_levels_151_to_175() -> void:
	await _win_levels(151, 175)


func test_win_levels_176_to_200() -> void:
	await _win_levels(176, 200)


func test_last_level_ends_in_level_select() -> void:
	await _win(Progress.LEVEL_COUNT)
	await _click_control("Hud/WinPanel/NextButton")
	await _scene_change()
	_check(_scene().name == "LevelSelect", "depois da última fase volta para a seleção")


func test_levels_fit_the_screen_and_share_scenery() -> void:
	var seen := {}
	for number in range(1, Progress.LEVEL_COUNT + 1):
		var data := LevelFiles.read(Level.data_path(number))
		_check(data.columns == LevelData.MIN_COLUMNS, "a fase %d cabe na tela" % number)
		var first := number - (number - 1) % LEVELS_PER_SCENERY
		_check(data.background == LevelFiles.read(Level.data_path(first)).background,
				"a fase %d usa o cenário do grupo dela" % number)
		_check(data.coin_count() == 3, "a fase %d tem três moedas" % number)
		_check(data.problem().is_empty(), "a fase %d é válida" % number)
		seen[data.background] = true
	_check(seen.size() == Progress.LEVEL_COUNT / LEVELS_PER_SCENERY, "cada grupo de fases tem um cenário próprio")


## Cada mundo só usa as próprias mecânicas. Os espetos ficam no castelo e o TNT, na mina do cânion.
func test_levels_are_thematic() -> void:
	var themed := {"skewer": "castle", "small_skewer": "castle", "tnt": "canyon", "saw": ""}
	for number in range(1, Progress.LEVEL_COUNT + 1):
		var data := LevelFiles.read(Level.data_path(number))
		for object in data.objects:
			var world: String = themed.get(object.type, data.background)
			if object.type in Mechanics.ALL and object.type != "button":
				world = Mechanics.ALL[object.type].world
			_check(world == data.background, "%s combina com a fase %d" % [object.type, number])


func test_crates_match_scenery() -> void:
	var worlds := {}
	for number in range(1, Progress.LEVEL_COUNT + 1):
		var data := LevelFiles.read(Level.data_path(number))
		if data.objects.any(func(object: Dictionary) -> bool: return object.type == "crate"):
			var path := data.crate_texture().resource_path
			_check(worlds.get(path, data.background) == data.background, "a caixa da fase %d é só do mundo dela" % number)
			worlds[path] = data.background
	var data := LevelData.create_empty()
	data.background = "space"
	data.objects.append(LevelData.new_object("crate", Vector2(200, 250)))
	var level := await _open_custom(data)
	_check(level.get_node("Crate/Sprite").texture.resource_path.ends_with("crates/space.webp"), "a caixa aparece com o desenho do cenário")
	data.background = "village"
	_check(data.crate_texture().resource_path.ends_with("crate.png"), "sem desenho próprio, vale a de madeira")


func test_level_select_worlds() -> void:
	Level.selected = 0
	Progress.unlock_level(43)
	await _open(LEVEL_SELECT)
	_check(_scene().get_node("%PageLabel").text == "Mundo 5", "abre no mundo da última fase liberada")
	_check(_scene().get_node("%WorldName").text == "Vilarejo", "mostra o nome do mundo")
	_check(_scene().get_node("%Grid").get_child(0).get_node("Number").text == "41", "o mundo começa na primeira fase dele")
	for world in 4:
		await _click_control("PreviousButton")
	_check(_scene().get_node("%WorldName").text == "Montanhas", "a seta volta os mundos")
	_check(not _scene().get_node("%PreviousButton").visible, "o primeiro mundo não tem seta de voltar")
	for world in 19:
		await _click_control("NextButton")
	_check(_scene().get_node("%WorldName").text == "Espaço", "a seta avança até o último mundo")
	_check(not _scene().get_node("%NextButton").visible, "o último mundo não tem seta de avançar")


func test_all_levels_unlocked_in_development() -> void:
	Level.selected = 0
	Progress.all_levels_unlocked = true
	await _open(LEVEL_SELECT)
	var buttons := _scene().get_node("%Grid").get_children()
	_check(buttons.all(func(b: BaseButton) -> bool: return not b.disabled), "todas as fases ficam liberadas")
	_check(Progress.is_level_unlocked(Progress.LEVEL_COUNT), "a última fase fica liberada")
	_check(_scene().get_node("%PageLabel").text == "Mundo 1", "abre no mundo do progresso real")
	Progress.all_levels_unlocked = false
	_check(not Progress.is_level_unlocked(2), "o progresso salvo não muda")


func test_next_button_opens_next_level() -> void:
	await _win(1)
	await _click_control("Hud/WinPanel/NextButton")
	await _scene_change()
	_check((_scene() as Level).number == 2, "o botão avançar abre a fase 2")


func test_lose_after_three_deaths() -> void:
	var level := await _open_level(1)
	for expected in [2, 1, 0]:
		await _kick(level, 80.0, 0.3)
		await _seconds(0.2)
		await _click(Vector2(960, 500))
		_check(level.attempts == expected + 1, "tocar na tela não reinicia a bola")
		await _click_control("Hud/TopBar/ResetButton")
		_check(level.attempts == expected, "restam %d tentativas" % expected)
		_check(level.get_node("%s/%%Attempts" % "Hud").text == str(expected), "a barra mostra %d" % expected)
		await _seconds(1.0)
	_check(level.finished and level.get_node("Hud/LosePanel").visible, "mostra o painel de derrota")
	_check(not is_instance_valid(level.ball), "não surge outra bola")
	_check(not Progress.is_level_unlocked(2), "perder não desbloqueia a fase 2")
	await _click_control("Hud/LosePanel/RestartButton")
	await _scene_change()
	_check((_scene() as Level).number == 1 and (_scene() as Level).attempts == 3, "reiniciar devolve as tentativas")


func test_right_click_resets_ball() -> void:
	var level := await _open_level(1)
	_mouse_button(Vector2(960, 500), true, MOUSE_BUTTON_RIGHT)
	_check(level.attempts == 3, "antes do chute, o botão direito não faz nada")
	await _kick(level, 80.0, 0.8)
	await _seconds(0.1)
	_press_escape()
	_mouse_button(Vector2(960, 500), true, MOUSE_BUTTON_RIGHT)
	_check(level.attempts == 3, "na pausa também não")
	await _seconds(0.6)
	_press_escape()
	_mouse_button(Vector2(960, 500), true, MOUSE_BUTTON_RIGHT)
	_check(level.attempts == 2, "com a bola em jogo, ele reinicia a bola")
	await _seconds(0.8)
	_check(is_instance_valid(level.ball) and not level.ball.kicked, "e surge uma bola nova")


func test_weak_pull_cancels_kick() -> void:
	var level := await _open_level(1)
	await _kick(level, 45.0, 0.05)
	await _seconds(0.2)
	_check(not level.ball.kicked and level.attempts == 3, "puxão curto não chuta")
	_check(not level.ball.get_node("Arrow").visible, "a seta some")


func test_aim_preview_matches_kick() -> void:
	var level := await _open_level(1)
	var preview := level.ball.get_node("AimPreview")
	var start := level.ball.global_position
	var to_screen := get_viewport().get_canvas_transform()
	_mouse_button(to_screen * start, true)
	level.ball._pointer = to_screen * (start - Vector2.from_angle(deg_to_rad(-60.0)) * 100.0)
	await _seconds(0.05)
	var dots: PackedVector2Array = preview._dots.duplicate()
	_check(dots.size() == 9, "a mira mostra a linha pontilhada")
	_mouse_button(level.ball._pointer, false)
	_check(level.ball.kicked and preview._dots.is_empty(), "a linha some ao chutar")
	var closest := INF
	for i in 80:
		await get_tree().physics_frame
		closest = minf(closest, level.ball.global_position.distance_to(dots[8]))
	_check(closest < 25.0, "a bola passa pelo último ponto, a %.1f px" % closest)


func test_tutorial_only_before_first_win() -> void:
	var level := await _open_level(1)
	_check(level.get_node("Tutorial/Hand").visible, "a mão ensina o puxão")
	await _kick(level, 80.0, 0.5)
	await _seconds(0.1)
	_check(not level.get_node("Tutorial/Hand").visible, "a mão some depois do chute")
	Progress.earn_stars(1, Progress.Star.GOAL)
	level = await _open_level(1)
	_check(not level.has_node("Tutorial"), "quem já venceu não vê a dica")


func test_kick_speed_and_direction() -> void:
	var level := await _open_level(1)
	await _kick(level, 60.0, 0.5)
	var expected := Vector2.from_angle(deg_to_rad(-60.0)) * 1000.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check(level.ball.linear_velocity.distance_to(expected) < 40.0,
			"meia força a 60 graus: esperado %s, obtido %s" % [expected, level.ball.linear_velocity])


func test_skewer_kills_ball() -> void:
	var data := LevelData.create_empty()
	data.objects.append(LevelData.new_object("skewer", Vector2(0, 250)))
	var level := await _open_custom(data)
	var first := level.ball
	await _kick(level, 0.0, 1.0)
	await _until(func() -> bool: return level.attempts < 3, 3.0)
	_check(level.attempts == 2, "o espeto mata a bola")
	await _seconds(0.6)
	_check(level.ball != first and not level.ball.kicked, "surge uma bola nova pronta para chutar")


func test_leaving_the_field_kills_ball() -> void:
	var level := await _open_level(1)
	await _kick(level, 175.0, 1.0)
	await _until(func() -> bool: return level.attempts < 3, 3.0)
	_check(level.attempts == 2, "sair do campo custa uma tentativa")


func test_bounce_makes_sound() -> void:
	var level := await _open_level(1)
	var bounce: AudioStream = level.ball.bounce_sound
	var played := func() -> bool: return Audio._effects.any(func(p: AudioStreamPlayer) -> bool: return p.stream == bounce)
	await _kick(level, 60.0, 0.4)
	await _seconds(0.1)
	_check(not played.call(), "o chute não faz som de quique")
	await _until(played, 3.0)
	_check(played.call(), "a bola faz som ao bater no chão")


func test_each_scenery_has_its_music() -> void:
	var tracks := {}
	for scenery: String in LevelData.BACKGROUNDS:
		var path: String = Audio.scenery_track_path(scenery)
		var track: AudioStreamOggVorbis = load(path)
		_check(track and track.loop and track.get_length() > 30.0, "%s tem música em laço" % scenery)
		tracks[FileAccess.get_md5(path)] = true
	_check(tracks.size() == LevelData.BACKGROUNDS.size(), "nenhuma música se repete")


func test_music_follows_scenery() -> void:
	var playing := func() -> String: return Audio._music.stream.resource_path.get_file().get_basename()
	await _open_level(1)
	await _seconds(0.6)
	_check(playing.call() == "mountains" and Audio._music.playing, "a fase 1 toca a música das montanhas")
	var started: float = Audio._music.get_playback_position()
	await _open_level(10)
	await _seconds(0.6)
	_check(playing.call() == "mountains" and Audio._music.get_playback_position() >= started, "a música continua até a fase 10")
	await _open_level(11)
	await _seconds(0.6)
	_check(playing.call() == "meadow" and Audio._music.playing, "a fase 11 muda a música")
	_check(is_equal_approx(Audio._music.volume_db, Audio.MUSIC_VOLUME_DB), "o volume volta depois da troca")
	await _open(LEVEL_SELECT)
	await _seconds(0.6)
	_check(Audio._music.stream == Audio.MENU_TRACK and Audio._music.playing, "a seleção de fases volta à música do menu")
	_check(Audio.MENU_TRACK.loop, "a música do menu toca em laço")
	# O áudio anda em tempo real, em blocos, e os quadros do teste passam mais rápido que ele.
	var deadline := Time.get_ticks_msec() + 5000
	while Audio._music.get_playback_position() <= 0.5 and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	var position: float = Audio._music.get_playback_position()
	await _open(MENU)
	await _seconds(0.6)
	_check(Audio._music.stream == Audio.MENU_TRACK and Audio._music.get_playback_position() >= position and position > 0.5, "a música do menu não recomeça entre as telas")


func test_falling_into_pit_kills_ball() -> void:
	var data := LevelData.create_empty()
	for column in range(-4, 4):
		for row in [3, 4]:
			data.set_terrain(Vector2i(column, row), "")
	var level := await _open_custom(data)
	await _kick(level, 0.0, 0.4)
	await _until(func() -> bool: return level.attempts < 3, 4.0)
	_check(level.attempts == 2, "cair no buraco custa uma tentativa")


func test_pause() -> void:
	var level := await _open_level(1)
	await _kick(level, 80.0, 0.8)
	await _seconds(0.1)
	await _click_control("Hud/TopBar/PauseButton")
	_check(get_tree().paused and level.attempts == 3, "pausar não mata a bola em jogo")
	var frozen_at := level.ball.position
	await _seconds(0.7)
	_check(level.ball.position == frozen_at, "a bola fica parada na pausa")
	await _click_control("Hud/PausePanel/Buttons/ResumeButton")
	await _seconds(0.1)
	_check(not get_tree().paused and level.ball.position != frozen_at, "continuar retoma a física")
	await _click_control("Hud/TopBar/PauseButton")
	await _seconds(0.7)
	await _click_control("Hud/PausePanel/Buttons/MenuButton")
	await _scene_change()
	_check(_scene().name == "Menu" and not get_tree().paused, "menu sai da pausa")


func test_debug_level_buttons() -> void:
	var level := await _open_level(1)
	_check(not level.get_node("Hud/TopBar/PreviousLevelButton").visible, "a primeira fase não mostra voltar")
	await _click_control("Hud/TopBar/NextLevelButton")
	await _scene_change()
	_check(_scene().number == 2, "avançar abre a fase seguinte")
	await _click_control("Hud/TopBar/PreviousLevelButton")
	await _scene_change()
	_check(_scene().number == 1, "voltar abre a fase anterior")
	level = await _open_level(Progress.LEVEL_COUNT)
	_check(level.get_node("Hud/TopBar/PreviousLevelButton").visible, "a última fase mostra voltar")
	_check(not level.get_node("Hud/TopBar/NextLevelButton").visible, "a última fase não mostra avançar")
	var custom := await _open_custom(LevelData.create_empty())
	_check(not custom.get_node("Hud/TopBar/PreviousLevelButton").visible \
			and not custom.get_node("Hud/TopBar/NextLevelButton").visible, "o teste do editor não mostra as setas")


func test_pause_edits_level() -> void:
	await _open_level(7)
	await _click_control("Hud/TopBar/PauseButton")
	await _seconds(0.7)
	await _click_control("Hud/PausePanel/Buttons/EditButton")
	await _scene_change()
	var editor := _scene()
	_check(editor.name == "LevelEditor" and not get_tree().paused, "Editar abre o editor")
	var path := Level.data_path(7)
	_check(editor.data.to_json() == LevelFiles.read(path).to_json(), "o editor mostra a fase pausada")
	_check(EditorSession.path == path and not EditorSession.has_unsaved_changes(), "a fase fica ligada ao arquivo dela")
	# Salva de verdade e devolve o arquivo original.
	var original := FileAccess.get_file_as_string(path)
	editor._name.text = "Outro nome"
	editor._name.text_changed.emit("Outro nome")
	editor._save()
	_check(LevelFiles.read(path).name == "Outro nome" and LevelFiles.list().is_empty(), "Salvar grava na fase do jogo")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(original)
	file.close()
	var custom := await _open_custom(LevelData.create_empty())
	_check(not custom.get_node("Hud").get_node("%EditButton").visible, "o teste do editor não mostra Editar")


func test_saved_text_keeps_level() -> void:
	for number in range(1, Progress.LEVEL_COUNT + 1):
		var data := LevelFiles.read(Level.data_path(number))
		_check(LevelData.from_json(data.to_text()).to_json() == data.to_json(), "salvar preserva a fase %d" % number)


func test_tnt_and_crates() -> void:
	var data := LevelData.create_empty()
	for y in [250, 150, 50, -50]:
		data.objects.append(LevelData.new_object("crate", Vector2(-130, y)))
	for x in [69, 383]:
		data.objects.append(LevelData.new_object("tnt", Vector2(x, 238)))
	var level := await _open_custom(data)
	await _seconds(3.0)
	var top: Node2D = level.get_node("Crate4")
	_check(top.position.distance_to(Vector2(-130.0, -50.0)) < 15.0, "a pilha de caixas fica de pé: %s" % top.position)
	_check(level.has_node("Tnt") and level.has_node("Tnt2"), "o chão não detona o TNT")
	var crate: RigidBody2D = level.get_node("Crate")
	var crate_x := crate.position.x
	level.get_node("Tnt").apply_central_impulse(Vector2(-600.0, 0.0))
	await _until(func() -> bool: return not level.has_node("Tnt"), 2.0)
	_check(not level.has_node("Tnt"), "o TNT explode ao bater na caixa")
	_check(level._shake > 5.0, "a explosão treme a câmera")
	await _seconds(2.0)
	_check(not level.has_node("Explosion"), "a explosão termina")
	_check(level.get_node("Camera").offset == Vector2.ZERO, "a câmera para de tremer")
	_check(crate.position.x < crate_x - 20.0, "a explosão empurra as caixas")


func test_camera_follows_and_returns() -> void:
	var data := LevelData.create_empty()
	data.resize(40)
	var level := await _open_custom(data)
	var camera: Camera2D = level.get_node("Camera")
	var start_x := camera.position.x
	await _kick(level, 30.0, 1.0)
	await _seconds(1.0)
	_check(absf(camera.position.x - level.ball.position.x) < 20.0, "a câmera segue a bola")
	await _click_control("Hud/TopBar/ResetButton")
	await _seconds(1.5)
	_check(absf(camera.position.x - start_x) < 1.0, "a câmera volta para a bola nova")


func test_coins_are_worth_once() -> void:
	var level := await _open_level(1)
	var coin: Coin = level.get_node("CoinSilver")
	coin.position = level.ball.position
	await _seconds(0.1)
	_check(not is_instance_valid(coin), "a moeda some ao ser coletada")
	_check(level.get_node("Hud/TopBar/Coins/Amount").text == "105", "a barra mostra o novo saldo")
	Progress.unlock_level(2)
	Progress.reload()
	_check(Progress.coins == 105 and Progress.is_level_unlocked(2), "o progresso sobrevive a reabrir o jogo")
	level = await _open_level(1)
	coin = level.get_node("CoinSilver")
	_check(coin.modulate.a < 0.5, "a moeda já coletada aparece apagada")
	coin.position = level.ball.position
	await _seconds(0.1)
	_check(Progress.coins == 105 and is_instance_valid(coin), "a moeda já coletada não vale de novo")


func test_stars() -> void:
	await _win(1)
	# O chute vencedor também pode pegar moedas no caminho.
	var values := {CoinBronze = 1, CoinSilver = 5, CoinGold = 10}
	var balance := 100 + 75 + 125
	for coin: String in values:
		if Progress.is_coin_taken(1, coin):
			balance += values[coin]
	_check(Progress.stars(1) == Progress.Star.GOAL | Progress.Star.FIRST_TRY, "gol de primeira vale duas estrelas")
	_check(Progress.coins == balance, "cada estrela nova paga moedas")
	await _win(1)
	_check(Progress.coins == balance, "repetir a estrela não paga de novo")
	for coin in ["CoinBronze", "CoinSilver", "CoinGold"]:
		Progress.take_coin(1, coin, 0)
	await _win(1)
	_check(Progress.star_count(1) == 3, "com todas as moedas a fase tem três estrelas")
	await _open(LEVEL_SELECT)
	_check(_scene().get_node("%TotalStars").text == "3/600", "a seleção de fases mostra o total")
	Progress.earn_stars(2, Progress.Star.GOAL)
	var level := await _open_level(2, _solutions[1][2])
	level.attempts = 2
	await _kick(level, _solutions[1][0], _solutions[1][1])
	await _until(func() -> bool: return level.finished, 5.0)
	_check(Progress.stars(2) == Progress.Star.GOAL, "gol na segunda tentativa não dá a estrela de primeira")


func test_shop_pages() -> void:
	await _open(SHOP)
	_check(BallSkins.ALL.size() == 100, "a loja tem 100 bolas")
	_check(not _scene().get_node("%PreviousButton").visible, "a primeira página não volta")
	var seen := []
	for page in 10:
		for card: ShopCard in _scene().get_node("%Grid").get_children():
			seen.append(card.item_id)
			var texture: Texture2D = card.get_node("%Ball").texture
			_check(texture == BallSkins.texture(card.item_id) and texture.get_width() >= 256, "%s tem desenho próprio" % card.item_id)
			_check_title(card)
		if page < 9:
			await _click_control("NextButton")
	_check(seen == BallSkins.ALL.keys(), "as páginas mostram todas as bolas, sem repetir")
	_check(not _scene().get_node("%NextButton").visible, "a última página não avança")
	await _click_control("PreviousButton")
	_check(_scene().get_node("%PageLabel").text == "81 a 90", "a seta volta uma página")


## Todas as moedas e estrelas do jogo precisam pagar todas as bolas e rastros.
func test_whole_shop_is_affordable() -> void:
	var income := Progress.INITIAL_COINS + Progress.LEVEL_COUNT * Progress.stars_value(3)
	for number in range(1, Progress.LEVEL_COUNT + 1):
		for object in LevelFiles.read(Level.data_path(number)).objects:
			if object.type.begins_with("coin_"):
				income += {"coin_gold": 10, "coin_silver": 5, "coin_bronze": 1}[object.type]
	var total := 0
	for kind: StringName in Progress.OWNED_KEYS:
		for id: String in Progress.SHOP_ITEMS[kind]:
			total += Progress.SHOP_ITEMS[kind][id].price
	_check(total <= income, "a loja custa %d e o jogo paga %d" % [total, income])


func test_buy_and_use_ball() -> void:
	Progress.coins = 200
	await _open(SHOP)
	await _show_item(&"ball", "gold")
	await _click_control("Grid/gold")
	await _click_control("Grid/gold")
	_check(Progress.coins == 200 and not Progress.is_owned(&"ball", "gold"), "sem moedas suficientes não compra")
	await _show_item(&"ball", "brazil")
	await _click_control("Grid/brazil")
	_check(not Progress.is_owned(&"ball", "brazil"), "o primeiro toque só pede confirmação")
	await _click_control("Grid/brazil")
	_check(Progress.is_owned(&"ball", "brazil") and Progress.coins == 50, "o segundo toque compra e desconta")
	_check(Progress.ball == "brazil", "a bola comprada passa a ser usada")
	_check(_scene().get_node("Coins/Amount").text == "50", "a loja mostra o novo saldo")
	Progress.reload()
	var level := await _open_level(1)
	_check(level.ball.get_node("Sprite").texture == BallSkins.texture("brazil"), "a fase usa a bola comprada")
	await _open(SHOP)
	_check(_scene().get_node("%Grid").has_node("brazil"), "a loja abre na página da bola em uso")
	await _show_item(&"ball", "classic")
	await _click_control("Grid/classic")
	_check(Progress.ball == "classic" and Progress.coins == 50, "voltar para a clássica é grátis")
	await _show_item(&"ball", "brazil")
	await _click_control("Grid/brazil")
	_check(Progress.ball == "brazil" and Progress.coins == 50, "bola comprada não é cobrada de novo")


func test_trail_pages() -> void:
	await _open(SHOP)
	await _click_control("TrailsTab")
	await get_tree().process_frame
	_check(BallTrails.ALL.size() == 100, "a loja tem 100 rastros")
	var seen := []
	var names := {}
	var looks := {}
	for page in 10:
		for card: ShopCard in _scene().get_node("%Grid").get_children():
			seen.append(card.item_id)
			names[card.get_node("%Title").text] = true
			var material: ShaderMaterial = card.get_node("%Trail").material
			looks[[material.get_shader_parameter(&"style"), material.get_shader_parameter(&"palette")]] = true
			_check_title(card)
			var ball: Control = card.get_node("%Ball")
			var gap := (ball.position + ball.size / 2.0).distance_to(card.get_node("%Trail").get_point_position(0))
			_check(gap < 1.0, "o rastro %s sai do centro da bola" % card.item_id)
		if page < 9:
			await _click_control("NextButton")
	_check(seen == BallTrails.ALL.keys(), "as páginas mostram todos os rastros, sem repetir")
	_check(names.size() == 100 and looks.size() == 100, "cada rastro tem nome e desenho próprios")
	_check(not _scene().get_node("%NextButton").visible, "a última página não avança")


func test_buy_and_use_trail() -> void:
	Progress.coins = 200
	await _open(SHOP)
	await _click_control("TrailsTab")
	await _show_item(&"trail", "galaxy")
	await _click_control("Grid/galaxy")
	await _click_control("Grid/galaxy")
	_check(Progress.coins == 200 and not Progress.is_owned(&"trail", "galaxy"), "sem moedas suficientes não compra")
	await _show_item(&"trail", "hearts")
	await _click_control("Grid/hearts")
	_check(not Progress.is_owned(&"trail", "hearts"), "o primeiro toque só pede confirmação")
	await _click_control("Grid/hearts")
	_check(Progress.is_owned(&"trail", "hearts") and Progress.coins == 50, "o segundo toque compra e desconta")
	Progress.reload()
	_check(Progress.trail == "hearts" and Progress.ball == "classic", "o rastro fica salvo e a bola não muda")
	var level := await _open_level(1)
	var style: int = level.ball.get_node("Trail").material.get_shader_parameter(&"style")
	_check(BallTrails.STYLES.keys()[style] == "hearts", "a fase usa o rastro comprado")
	await _open(SHOP)
	await _click_control("TrailsTab")
	_check(_scene().get_node("%Grid").has_node("hearts"), "a aba abre na página do rastro em uso")
	await _show_item(&"trail", "classic")
	await _click_control("Grid/classic")
	_check(Progress.trail == "classic" and Progress.coins == 50, "voltar para o clássico é grátis")
	await _show_item(&"trail", "hearts")
	await _click_control("Grid/hearts")
	_check(Progress.trail == "hearts" and Progress.coins == 50, "rastro comprado não é cobrado de novo")
	await _click_control("BallsTab")
	_check(_scene().get_node("%Grid").has_node("portugal"), "a outra aba volta para as bolas")


## Quem ganhou estrelas quando elas valiam menos recebe a diferença, uma vez só.
func test_old_stars_are_paid() -> void:
	Progress.earn_stars(1, 7)
	_check(Progress.coins == Progress.INITIAL_COINS + 375, "estrela nova já paga o valor atual")
	Progress.reload()
	_check(Progress.coins == Progress.INITIAL_COINS + 375, "e não é paga de novo")
	# Sem o valor salvo, cada estrela tinha pagado 25.
	for paid: int in [25, 75]:
		var old := ConfigFile.new()
		old.set_value("player", "coins", 40)
		if paid != 25:
			old.set_value("player", "star_reward", paid)
		old.set_value("stars", "1", 7)
		old.set_value("stars", "2", 1)
		old.save(Progress.save_path)
		Progress.reload()
		Progress.reload()
		_check(Progress.coins == 40 + 375 + 75 - 4 * paid, "o progresso que pagou %d por estrela recebe a diferença uma vez" % paid)
	Progress.earn_stars(2, Progress.Star.FIRST_TRY)
	_check(Progress.coins == 40 + 375 + 75 - 4 * 75 + 125, "a segunda estrela da fase paga mais que a primeira")


## O progresso de quando cada mundo tinha cinco fases vai para os números novos, uma vez só.
func test_old_levels_are_moved() -> void:
	var old := ConfigFile.new()
	old.set_value("player", "star_reward", Progress.STAR_REWARDS)
	for number in range(2, 9):
		old.set_value("levels", str(number), true)
	old.set_value("stars", "5", 7)
	old.set_value("stars", "7", 3)
	old.set_value("level_coins", "7", ["CoinGold"])
	old.save(Progress.save_path)
	Progress.reload()
	Progress.reload()
	_check(Progress.stars(5) == 7 and Progress.stars(12) == 3 and Progress.stars(7) == 0, "as estrelas acompanham as fases")
	_check(Progress.is_coin_taken(12, "CoinGold") and not Progress.is_coin_taken(7, "CoinGold"), "as moedas pegas também")
	_check(Progress.is_level_unlocked(13) and not Progress.is_level_unlocked(14), "o mundo seguinte continua aberto até onde estava")
	_check(Progress.is_level_unlocked(6) and not Progress.is_level_unlocked(7), "a primeira fase nova do mundo vencido fica aberta")
	_check(Progress.last_unlocked_level() == 13, "a seleção abre no mundo em que o jogador parou")
	_check(Progress.coins == Progress.INITIAL_COINS, "mudar os números não paga nada")
	_reset_progress()
	Progress.earn_stars(7, Progress.Star.GOAL)
	Progress.reload()
	_check(Progress.stars(7) == Progress.Star.GOAL, "o progresso novo não muda de lugar")


## Todas as estrelas pagam o prêmio uma vez só, inclusive a quem já as tinha.
func test_all_stars_prize() -> void:
	for number in range(2, Progress.LEVEL_COUNT + 1):
		Progress.earn_stars(number, 7)
	Progress.earn_stars(1, Progress.Star.GOAL | Progress.Star.ALL_COINS)
	_check(not Progress.has_prize() and Progress.coins < Progress.ALL_STARS_PRIZE, "com 599 estrelas ainda não há prêmio")
	var balance := Progress.coins
	await _win(1)
	_check(Progress.coins >= balance + Progress.ALL_STARS_PRIZE, "a última estrela paga o prêmio")
	_check(_scene().get_node("Hud/%Prize").visible, "o painel de vitória mostra o prêmio")
	balance = Progress.coins
	Progress.reload()
	await _win(1)
	_check(Progress.coins == balance, "o prêmio não é pago de novo")
	_check(not _scene().get_node("Hud/%Prize").visible, "nem aparece de novo no painel")
	Progress._config.erase_section_key("player", "all_stars_prize")
	Progress._config.save(Progress.save_path)
	Progress.reload()
	_check(Progress.coins == balance + Progress.ALL_STARS_PRIZE, "quem já tinha todas recebe ao abrir o jogo")


func test_buy_specials() -> void:
	Progress.coins = 200
	await _open(SHOP)
	await _click_control("SpecialsTab")
	await get_tree().process_frame
	var cards := _scene().get_node("%Grid").get_children()
	_check(cards.map(func(card: ShopCard) -> String: return card.item_id) == Specials.ALL.keys(), "a aba mostra todos os especiais")
	for card: ShopCard in cards:
		_check_title(card)
	var id: String = Specials.ALL.keys()[0]
	var price: int = Specials.ALL[id].price
	Progress.coins = price * 2 + 1
	await _click_control("Grid/" + id)
	_check(Progress.special_count(id) == 0, "o primeiro toque só pede confirmação")
	_check(_scene().get_node("%Description").text == Specials.ALL[id].description, "e explica o efeito")
	var price_label: Label = _scene().get_node("%Grid").get_child(0).get_node("%Price")
	var info: Control = _scene().get_node("%Grid").get_child(0).get_node("%InfoButton")
	var question := price_label.position.x + (price_label.size.x - price_label.get_minimum_size().x) / 2.0
	_check(info.position.x + info.size.x <= question, "a pergunta da compra não cobre o botão de informação")
	await _click_control("Grid/" + id)
	_check(Progress.special_count(id) == 1 and Progress.coins == price + 1, "o segundo toque compra e desconta")
	await _click_control("Grid/" + id)
	await _click_control("Grid/" + id)
	_check(Progress.special_count(id) == 2 and Progress.coins == 1, "o especial pode ser comprado de novo")
	await _click_control("Grid/" + id)
	await _click_control("Grid/" + id)
	_check(Progress.special_count(id) == 2 and Progress.coins == 1, "sem moedas suficientes não compra")
	Progress.reload()
	_check(Progress.special_count(id) == 2, "o estoque fica salvo")


func test_special_info() -> void:
	await _open(SHOP)
	_check(not _scene().get_node("%Grid").get_child(0).get_node("%InfoButton").visible, "bolas não têm explicação")
	await _click_control("SpecialsTab")
	await get_tree().process_frame
	var info: SpecialInfo = _scene().get_node("%SpecialInfo")
	var text: Label = info.get_node("%Text")
	for id: String in Specials.ALL:
		await _click_control("Grid/%s/InfoButton" % id)
		_check(info.visible and info.get_node("%Title").text == Specials.ALL[id].name, "o botão explica %s" % id)
		_check(text.text == Specials.ALL[id].details and text.get_minimum_size().y <= 320.0, "o texto de %s cabe no diálogo" % id)
		await _seconds(0.3)
		await _click_control("SpecialInfo/Panel/CloseButton")
		_check(not info.visible, "Fechar fecha a explicação")
	_check(_scene()._confirming == "", "ver a explicação não inicia a compra")
	await _click_control("Grid/ghost/InfoButton")
	_press_escape()
	_check(not info.visible and _scene().scene_file_path == SHOP, "Esc fecha só a explicação")
	await _click_control("Grid/ghost/InfoButton")
	await _click(Vector2(20, 1000))
	_check(not info.visible, "tocar fora também fecha")


func test_special_buttons() -> void:
	_stock("second_kick", 2)
	var level := await _open_level(1)
	var button: SpecialButton = level.get_node("Hud/%Specials/second_kick")
	_check(button.visible and not button.disabled, "o botão aparece e já vale antes do chute")
	_check(not level.get_node("Hud/%Specials/ghost").visible, "quem não tem o especial não vê o botão")
	await _shoot(level, Vector2(0, -300), Vector2.ZERO, 0.05)
	await _click_control("Hud/TopBar/Specials/second_kick")
	_check(Progress.special_count("second_kick") == 1 and level.ball.can_rekick, "o botão gasta um e ativa o efeito")
	await _seconds(0.05)
	_check(button.disabled, "o mesmo especial não se acumula")
	level.ball.die()
	await _seconds(0.8)
	_check(Progress.special_count("second_kick") == 1, "perder a bola não devolve o especial")
	await _shoot(level, Vector2(0, -300), Vector2.ZERO, 0.05)
	_press_key(KEY_1)
	_check(Progress.special_count("second_kick") == 0 and level.ball.can_rekick, "a tecla 1 usa o primeiro especial")
	level.ball.die()
	await _seconds(0.8)
	await _shoot(level, Vector2(0, -300), Vector2.ZERO, 0.05)
	_check(not level.use_special("second_kick"), "sem estoque não há efeito")


func test_special_keys_follow_the_screen() -> void:
	_stock("freeze", 1)
	_stock("slow_motion", 1)
	var level := await _open_level(1)
	_press_key(KEY_3)
	_press_key(KEY_2)
	_check(Progress.special_count("slow_motion") == 0 and Progress.special_count("freeze") == 1,
			"a tecla 2 usa o segundo botão que aparece")
	level.ball.die()
	await _seconds(0.1)


func test_special_second_kick() -> void:
	_stock("second_kick", 1)
	var level := await _open_custom(LevelData.create_empty())
	await _shoot(level, Vector2(-250, -100), Vector2(1000, -100), 0.2)
	_check(level.use_special("second_kick") and Engine.time_scale < 0.1, "o tempo quase para")
	await _kick(level, 90.0, 0.6)
	await _seconds(0.1)
	_check(Engine.time_scale == 1.0 and level.ball.linear_velocity.y < -900.0, "o segundo chute sai e solta o tempo")


## Antes do chute, o segundo chute e o fantasma ficam guardados para um toque, um de cada vez.
func test_specials_wait_for_tap() -> void:
	_stock("second_kick", 1)
	_stock("ghost", 1)
	var level := await _open_custom(LevelData.create_empty())
	_check(level.use_special("ghost") and level.use_special("second_kick"), "os dois são aceitos antes do chute")
	await _seconds(1.5)
	_check(not level.ball.is_ghost() and Engine.time_scale == 1.0 and level.attempts == 3, "nada muda enquanto a bola espera")
	await _kick(level, 80.0, 0.9)
	await _seconds(0.2)
	_check(level.ball.kicked and not level.ball.can_rekick and not level.ball.is_ghost(), "o chute sozinho não ativa nenhum")
	await _click(Vector2(400, 300))
	_check(level.ball.can_rekick and Engine.time_scale < 0.1 and not level.ball.is_ghost(), "o primeiro toque ativa só o último")
	await _kick(level, 90.0, 0.6)
	await _seconds(0.1)
	_check(level.ball.linear_velocity.y < -900.0 and not level.ball.is_ghost(), "mirar o segundo chute não gasta o outro")
	await _click(Vector2(400, 300))
	_check(level.ball.is_ghost(), "o toque seguinte ativa o fantasma")
	await _until(func() -> bool: return not level.ball.is_ghost(), 2.0)
	_check(not level.ball.is_ghost(), "e ele acaba sozinho")


## Congelar e câmera lenta agem na hora, mas o tempo deles só conta depois do chute.
func test_specials_before_kick() -> void:
	_stock("freeze", 1)
	_stock("slow_motion", 1)
	var level := await _open_mechanic("eagle", Vector2(300, -100))
	var eagle: Node2D = level.get_children().filter(func(node: Node) -> bool: return node is Mechanic)[0]
	_check(level.use_special("freeze"), "congela antes do chute")
	var time: float = eagle.time
	await _seconds(6.0)
	_check(eagle.time == time, "a águia espera o chute parada")
	# Outra parada mais curta no meio não encerra esta.
	level.stop_obstacles(0.5)
	await _seconds(1.0)
	_check(eagle.time == time, "o gongo não encurta o efeito")
	await _shoot(level, Vector2(-400, 100), Vector2.ZERO, 4.0)
	_check(eagle.time == time, "depois do chute, ela ainda fica parada")
	await _seconds(1.5)
	_check(eagle.time > time, "e volta a se mover no fim do tempo")
	level.ball.die()
	await _seconds(0.8)
	_check(level.use_special("slow_motion"), "a câmera lenta também vale antes do chute")
	await _seconds(6.0)
	_check(is_equal_approx(Engine.time_scale, 0.35), "ela espera o chute")
	await _shoot(level, Vector2(-400, -300), Vector2.ZERO, 5.5)
	_check(Engine.time_scale == 1.0, "e acaba depois dele")


func test_special_freeze() -> void:
	_stock("freeze", 2)
	var level := await _open_custom(LevelData.create_empty())
	await _shoot(level, Vector2(-250, -100), Vector2.ZERO, 0.1)
	_check(not level.use_special("freeze") and Progress.special_count("freeze") == 2, "sem nada para parar, ele não é gasto")
	level = await _open_mechanic("eagle", Vector2(300, -100))
	var eagle: Node2D = level.get_children().filter(func(node: Node) -> bool: return node is Mechanic)[0]
	await _shoot(level, Vector2(-400, 100), Vector2.ZERO, 0.1)
	_check(level.use_special("freeze"), "congela a águia")
	var time: float = eagle.time
	await _seconds(2.0)
	_check(eagle.time == time, "ela fica parada")
	level.ball.die()
	await _seconds(1.0)
	_check(eagle.time == time, "e continua parada para a próxima bola")
	await _seconds(2.5)
	_check(eagle.time > time, "depois ela volta a se mover")


func test_special_ghost() -> void:
	_stock("ghost", 1)
	var data := LevelData.create_empty()
	for y in [0, 1, 2]:
		data.terrain[Vector2i(2, y)] = Terrain.BLOCK
	var level := await _open_custom(data)
	await _shoot(level, Vector2(-100, 100), Vector2(1400, -250), 0.05)
	_check(level.use_special("ghost") and level.ball.is_ghost(), "a bola vira fantasma")
	await _seconds(0.35)
	_check(level.ball.position.x > 330.0, "ela atravessa a parede: %.0f" % level.ball.position.x)
	await _shoot(level, Vector2(0, -300), Vector2.ZERO, 0.7)
	_check(not level.ball.is_ghost() and level.ball.modulate == Color.WHITE, "depois ela volta a ser sólida")


func test_special_slow_motion() -> void:
	_stock("slow_motion", 2)
	_stock("second_kick", 1)
	var level := await _open_custom(LevelData.create_empty())
	await _shoot(level, Vector2(0, -300), Vector2.ZERO, 0.05)
	_check(level.use_special("slow_motion") and is_equal_approx(Engine.time_scale, 0.35), "o tempo fica mais lento")
	_check(level.use_special("second_kick") and Engine.time_scale < 0.1, "dá para somar outro especial, e vale o tempo mais lento")
	await _kick(level, 90.0, 0.6)
	await _seconds(0.1)
	_check(is_equal_approx(Engine.time_scale, 0.35), "depois do segundo chute, a câmera lenta continua")
	_press_escape()
	_check(Engine.time_scale == 1.0, "a pausa anima na velocidade normal")
	await _seconds(0.6)
	_press_escape()
	_check(is_equal_approx(Engine.time_scale, 0.35), "e a câmera lenta volta depois dela")
	await _seconds(5.0)
	_check(Engine.time_scale == 1.0, "o tempo volta ao normal sozinho")
	await _shoot(level, Vector2(0, -300), Vector2.ZERO, 0.05)
	level.use_special("slow_motion")
	await _open(MENU)
	_check(Engine.time_scale == 1.0, "sair da fase solta o tempo")


func test_special_long_aim() -> void:
	_stock("long_aim", 2)
	var level := await _open_custom(LevelData.create_empty())
	var ball := level.ball
	var preview: Node2D = ball.get_node("AimPreview")
	var dots := func() -> int:
		var to_screen := get_viewport().get_canvas_transform()
		_mouse_button(to_screen * ball.global_position, true)
		_mouse_motion(to_screen * (ball.global_position + Vector2(-60, 100)))
		await get_tree().process_frame
		var count: int = preview._dots.size()
		# Voltar o dedo à bola cancela o chute.
		_mouse_button(to_screen * ball.global_position, false)
		return count
	var short: int = await dots.call()
	_check(level.use_special("long_aim"), "a mira longa vale antes do chute")
	await _seconds(6.0)
	_check(await dots.call() > short * 3, "a linha fica bem mais longa e espera o chute")
	await _kick(level, 60.0, 0.6)
	await _seconds(0.1)
	_check(not ball.long_aim, "ela acaba no chute")
	_check(not level.use_special("long_aim") and Progress.special_count("long_aim") == 1, "com a bola em voo, não é gasta à toa")


func test_special_brake() -> void:
	_stock("brake", 2)
	var level := await _open_custom(LevelData.create_empty())
	await _shoot(level, Vector2(-300, -300), Vector2(1200, -300), 0.2)
	_check(level.use_special("brake"), "o freio vale em voo")
	var start := level.ball.position
	await _seconds(0.4)
	_check(absf(level.ball.position.x - start.x) < 25.0 and level.ball.position.y > start.y + 30.0, "a bola cai reta")
	level.ball.die()
	await _seconds(0.8)
	_check(level.use_special("brake"), "ele também pode ser guardado antes do chute")
	await _kick(level, 60.0, 0.8)
	await _seconds(0.2)
	_check(level.ball.linear_velocity.x > 300.0, "o chute sai normal")
	await _click(Vector2(400, 300))
	await _seconds(0.05)
	_check(absf(level.ball.linear_velocity.x) < 30.0, "o toque freia a bola")


func test_special_shield() -> void:
	_stock("shield", 2)
	var level := await _open_mechanic("shuriken", Vector2(0, -100), {range = 0.0})
	_check(level.use_special("shield"), "o escudo vale antes do chute")
	await _shoot(level, Vector2(-300, -100), Vector2(1200, -100), 0.45)
	_check(level.attempts == 3 and level.ball.position.x > 150.0, "a bola passa pelo perigo")
	level.ball.teleport(Vector2(-300, -400), Vector2.ZERO)
	await _seconds(0.8)
	_check(not level.ball.shielded, "e o escudo se quebra")
	level.ball.teleport(Vector2(-300, -100), Vector2(1200, -100))
	await _seconds(0.45)
	_check(level.attempts == 2, "a segunda batida custa a tentativa")
	await _seconds(0.8)
	_check(level.use_special("shield"), "a bola nova aceita outro escudo")
	level.ball.teleport(Vector2(0, 800), Vector2.ZERO)
	await _seconds(0.1)
	_check(level.attempts == 1, "ele não segura a bola que sai do campo")


func test_special_light_gravity() -> void:
	_stock("light_gravity", 2)
	var level := await _open_custom(LevelData.create_empty())
	await _shoot(level, Vector2(0, -400), Vector2.ZERO, 0.5)
	var normal := level.ball.position.y + 400.0
	level.ball.die()
	await _seconds(0.8)
	_check(level.use_special("light_gravity"), "a gravidade leve vale antes do chute")
	await _shoot(level, Vector2(0, -400), Vector2.ZERO, 0.5)
	var light := level.ball.position.y + 400.0
	_check(absf(light / normal - LightGravity.FACTOR) < 0.05, "a bola cai mais devagar: %.0f em vez de %.0f" % [light, normal])
	await _seconds(5.0)
	_check(level.ball.gravity_factor == 1.0, "a gravidade volta ao normal")
	level.ball.die()
	await _seconds(0.8)
	level.use_special("light_gravity")
	# A mira precisa contar com a queda mais lenta.
	var ball := level.ball
	var preview: Node2D = ball.get_node("AimPreview")
	var to_screen := get_viewport().get_canvas_transform()
	_mouse_button(to_screen * ball.global_position, true)
	_mouse_motion(to_screen * (ball.global_position + Vector2(-80, 120)))
	await get_tree().process_frame
	var last: Vector2 = preview._dots[-1]
	var time: float = preview._dots.size() * preview.DOT_INTERVAL
	_mouse_button(to_screen * (ball.global_position + Vector2(-80, 120)), false)
	await _seconds(time)
	_check(ball.global_position.distance_to(last) < 25.0, "a bola segue a mira: %s e %s" % [ball.global_position, last])


func test_special_coin_magnet() -> void:
	_stock("coin_magnet", 2)
	var level := await _open_custom(LevelData.create_empty())
	_check(not level.use_special("coin_magnet") and Progress.special_count("coin_magnet") == 2, "sem moedas na fase, ele não é gasto")
	var data := LevelData.create_empty()
	data.objects.append(LevelData.new_object("coin_gold", Vector2(0, -300)))
	data.objects.append(LevelData.new_object("coin_silver", Vector2(700, -300)))
	level = await _open_custom(data)
	var near: Coin = level.get_node("CoinGold")
	var far: Coin = level.get_node("CoinSilver")
	await _shoot(level, Vector2(-250, -300), Vector2.ZERO, 0.02)
	_check(level.use_special("coin_magnet"), "o ímã vale em voo")
	await _seconds(0.5)
	_check(not is_instance_valid(near), "a moeda próxima vem até a bola")
	_check(is_instance_valid(far) and far.position == Vector2(700, -300), "a distante fica no lugar")
	await _shoot(level, Vector2(440, -300), Vector2(0, -300), 0.08)
	_check(far.position != Vector2(700, -300), "ao se aproximar, ela também é puxada")
	level.ball.die()
	await _seconds(0.8)
	_check(far.position.distance_to(Vector2(700, -300)) < 1.0, "a moeda que não chegou volta para o lugar")


func test_mechanics_table() -> void:
	for scenery: String in LevelData.BACKGROUNDS:
		var count := Mechanics.ALL.keys().filter(func(id: String) -> bool: return Mechanics.ALL[id].world == scenery and id != "button").size()
		_check(count == 0 or count >= 4, "%s tem ao menos quatro mecânicas, e não %d" % [scenery, count])
	_check(Mechanics.ALL.size() == 101, "são 100 mecânicas e o botão")
	for id: String in Mechanics.ALL:
		var object := LevelData.new_object(id, Vector2(50, 0))
		for key in LevelData.OPTIONS:
			_check((key in object) == (key in Mechanics.ALL[id]), "%s guarda a opção %s" % [id, key])
		var data := LevelData.create_empty()
		data.objects.append(object)
		_check(LevelData.from_json(data.to_json()).to_json() == data.to_json(), "%s sobrevive ao arquivo" % id)
		_check(Mechanics.icon(id) != null, "%s tem ícone" % id)


func test_mechanic_frames() -> void:
	for file: String in MechanicFrames.ALL:
		var texture: Texture2D = load(Mechanic.SPRITES % file)
		var fill: Vector2 = MechanicFrames.ALL[file].fill
		_check(texture.get_width() % MechanicFrames.COUNT == 0, "%s tem quadros de largura igual" % file)
		_check(fill.x > 0.4 and fill.y > 0.4 and fill.x <= 1.0 and fill.y <= 1.0, "%s ocupa boa parte do quadro" % file)
	for id in ["mole", "crab", "keeper", "geyser"]:
		var level := await _open_mechanic(id, Vector2(200, 200))
		var sprite: Sprite2D = _animated(level)
		var seen := {}
		for i in 60:
			seen[sprite.frame] = true
			await _seconds(0.02)
		_check(seen.size() == MechanicFrames.COUNT, "%s passa por todos os quadros" % id)
	var level := await _open_mechanic("plant", Vector2(100, 206))
	var plant := _animated(level)
	await _shoot(level, Vector2(-100, 200), Vector2(1000, 0), 0.35)
	_check(level.ball.holder != null and plant.frame >= 2, "a planta fecha a boca ao engolir")


## Primeiro sprite com quadros de animação da fase.
func _animated(level: Level) -> Sprite2D:
	for sprite: Sprite2D in level.find_children("*", "Sprite2D", true, false):
		if sprite.hframes > 1:
			return sprite
	return null


func test_editor_places_mechanics() -> void:
	await _open(EDITOR)
	var editor := _scene()
	var world: OptionButton = editor.get_node("%WorldOption")
	var grid: Container = editor.get_node("%MechanicGrid")
	_check(world.item_count == 20, "o editor lista os mundos com mecânicas")
	var seen := {}
	for index in world.item_count:
		world.select(index)
		world.item_selected.emit(index)
		for button: Button in grid.get_children():
			seen[String(button.name)] = true
			_check(button.icon != null, "%s tem ícone" % button.name)
	_check(seen.size() == Mechanics.ALL.size(), "todas as mecânicas estão no painel")
	editor._edit_field(func() -> void: editor.data.background = "castle")
	_check(grid.has_node("drawbridge") and grid.has_node("button"), "o painel acompanha o cenário da fase")
	editor._select_tool("drawbridge")
	await _click(_editor_point(Vector2(0, 150)))
	editor._select_tool("catapult")
	await _click(_editor_point(Vector2(300, 250)))
	_check(editor.data.objects.size() == 2, "as mecânicas são colocadas com um clique")
	_check(editor.data.objects[0].y + 160.0 == 300.0, "e as de chão encaixam nele")
	await _seconds(0.2)
	_check(editor.get_node("Canvas/Objects").get_child(0)._body.rotation < -1.5, "a ponte levadiça aparece em pé")
	editor._select_tool("select")
	await _click(_editor_point(Vector2(300, 250)))
	_check(editor.get_node("%AngleRow").visible and not editor.get_node("%LinkRow").visible, "só aparecem as opções do objeto")
	editor.get_node("%AngleSpin").value = 120.0
	_check(editor.data.objects[1].angle == 120.0, "o campo muda o ângulo")
	_check(not editor.data.objects[0].has("angle"), "e não mexe no resto")
	editor._select_tool("shield")
	editor._select_tool("saw")
	_check(editor.tool == "saw", "as ferramentas comuns continuam funcionando")
	# Todas precisam poder ser desenhadas paradas no editor.
	for id: String in Mechanics.ALL:
		editor.data.objects.append(LevelData.new_object(id, Vector2(0, 0)))
	editor._canvas.refresh()
	_check(editor.get_node("Canvas/Objects").get_child_count() == editor.data.objects.size(), "o editor mostra todas")


func test_mechanic_loose_rock() -> void:
	var level := await _open_mechanic("loose_rock", Vector2(100, 242))
	var rock: Node2D = level.get_node("LooseRock").get_child(0)
	_check(rock.position.is_zero_approx(), "a pedra espera parada")
	await _shoot(level, Vector2(-200, 240), Vector2(1200, 0), 0.8)
	_check(rock.position.x > 100.0, "a pedra rola quando atingida: %.0f" % rock.position.x)


func test_mechanic_seesaw() -> void:
	var level := await _open_mechanic("seesaw", Vector2(100, 250))
	var plank: Node2D = level.get_node("Seesaw").get_child(0)
	await _shoot(level, Vector2(230, -50), Vector2(0, 300), 0.7)
	_check(plank.rotation > 0.15 and plank.position.length() < 60.0, "a gangorra inclina com o peso: %.2f" % plank.rotation)


func test_mechanic_echo_rock() -> void:
	var level := await _open_mechanic("echo_rock", Vector2(100, 238))
	await _shoot(level, Vector2(-100, 240), Vector2(800, 0), 0.25)
	_check(level.ball.linear_velocity.x < -950.0, "o primeiro quique volta mais forte: %s" % level.ball.linear_velocity)
	await _shoot(level, Vector2(-100, 240), Vector2(800, 0), 0.25)
	_check(level.ball.linear_velocity.x > -300.0, "o segundo não: %s" % level.ball.linear_velocity)


func test_mechanic_zipline() -> void:
	var level := await _open_mechanic("zipline", Vector2(-400, -100), {range = 800.0})
	var zipline: Mechanic = level.get_node("Zipline")
	await _shoot(level, Vector2(-400, 100), Vector2(150, -700), 0.6)
	_check(level.ball.holder == zipline and zipline._hint.visible, "a bola engancha no cabo")
	var start := level.ball.position
	await _seconds(0.3)
	_check(level.ball.position.x > start.x + 100.0 and level.ball.position.y > start.y, "e desliza por ele")
	await _click(Vector2(400, 300))
	_check(level.ball.holder == null and level.ball.linear_velocity.x > 400.0, "o toque solta a bola no embalo")
	level.ball.die()
	await _seconds(0.8)
	await _shoot(level, Vector2(-400, 100), Vector2(150, -700), 0.6)
	await _until(func() -> bool: return level.ball.holder == null, 3.0)
	_check(level.ball.position.x > 300.0, "sem o toque, ela só solta no fim do cabo")


func test_mechanic_mushroom() -> void:
	var level := await _open_mechanic("mushroom", Vector2(100, 255))
	await _shoot(level, Vector2(100, 0), Vector2(0, 100), 0.75)
	_check(level.ball.position.y < 100.0 and level.ball.linear_velocity.y < 0.0, "o cogumelo joga a bola para cima")


func test_mechanic_mole() -> void:
	var level := await _open_mechanic("mole", Vector2(100, 228))
	var mole: Node2D = level.get_node("Mole")._body
	var heights := [INF, -INF]
	for i in 330:
		await get_tree().physics_frame
		heights = [minf(heights[0], mole.position.y), maxf(heights[1], mole.position.y)]
	_check(heights[0] < 5.0 and heights[1] > 140.0, "a toupeira sai e se esconde: %s" % [heights])
	await _until(func() -> bool: return mole.position.y < 1.0, 3.0)
	await _shoot(level, Vector2(-50, 230), Vector2(900, 0), 0.2)
	_check(level.ball.linear_velocity.x < -500.0, "a toupeira rebate a bola")


func test_mechanic_balloon() -> void:
	var level := await _open_mechanic("balloon", Vector2(0, 100))
	var balloon: Mechanic = level.get_node("Balloon")
	await _shoot(level, Vector2(-250, 100), Vector2(1000, -100), 0.6)
	_check(level.ball.holder == balloon, "o balão pega a bola")
	var start := level.ball.position
	await _seconds(0.5)
	_check(level.ball.position.y < start.y - 100.0 and level.ball.position.x > start.x, "e sobe com um pouco do embalo dela")
	await _click(Vector2(400, 300))
	_check(level.ball.holder == null and balloon._popped, "o toque estoura o balão")
	level.ball.die()
	await _seconds(0.8)
	_check(not balloon._popped, "a bola nova encontra o balão cheio")
	await _shoot(level, Vector2(-250, 100), Vector2(1000, -100), 0.6)
	await _until(func() -> bool: return level.ball.holder == null, 4.0)
	_check(level.ball.position.y < -300.0, "sem o toque, ele estoura no fim da subida")


func test_mechanic_windmill() -> void:
	var level := await _open_mechanic("windmill", Vector2(100, 0), {speed = 200.0})
	level.ball.gravity_scale = 0.0
	await _shoot(level, Vector2(200, -100), Vector2.ZERO, 1.2)
	_check(level.ball.linear_velocity.length() > 200.0, "as pás empurram a bola: %s" % level.ball.linear_velocity)


func test_mechanic_wave() -> void:
	var level := await _open_mechanic("wave", Vector2(100, 235))
	await _shoot(level, Vector2(280, 250), Vector2.ZERO, 0.1)
	var fastest := 0.0
	for i in 480:
		await get_tree().physics_frame
		fastest = maxf(fastest, level.ball.linear_velocity.x)
	_check(fastest > 250.0, "a onda arrasta a bola: %.0f" % fastest)


func test_mechanic_parasol() -> void:
	var level := await _open_mechanic("parasol", Vector2(100, 176))
	var parasol: Mechanic = level.get_node("Parasol")
	_check(parasol._solid and parasol._sprite.visible and not parasol._closed_sprite.visible, "o guarda-sol começa só aberto")
	await _until(func() -> bool: return not parasol._solid, 3.0)
	await _until(func() -> bool: return parasol._solid, 3.0)
	await _shoot(level, Vector2(120, -60), Vector2(0, 600), 0.2)
	_check(level.ball.linear_velocity.y < -100.0, "aberto, o guarda-sol rebate: %s" % level.ball.linear_velocity)
	await _until(func() -> bool: return not parasol._solid, 3.0)
	await _shoot(level, Vector2(120, -60), Vector2(0, 600), 0.4)
	_check(level.ball.position.y > 200.0, "fechado, ele deixa passar")


func test_mechanic_crab() -> void:
	var level := await _open_mechanic("crab", Vector2(100, 251))
	var crab: Mechanic = level.get_node("Crab")
	await _shoot(level, crab._car.global_position + Vector2(0, -140), Vector2(0, 200), 0.4)
	_check(level.ball.holder == crab, "o caranguejo pega a bola")
	await _until(func() -> bool: return level.ball.holder == null, 3.0)
	_check(level.ball.linear_velocity.y < -400.0, "e joga no fim do caminho")


func test_mechanic_sand() -> void:
	var level := await _open_mechanic("sand", Vector2(-700, -200), {range = 400.0})
	var sand: Mechanic = level.get_node("Sand")
	_draw_line([-100, 200, 0, 150, 100, 100])
	_check(sand._points.size() == 3 and sand._left < 200.0, "o dedo desenha a areia e gasta o balde")
	_check(level.attempts == 3 and not level.ball.kicked, "desenhar não chuta a bola")
	_draw_line([-100, 0, 900, 0])
	_check(sand._points.size() == 2 and is_equal_approx(sand._points[1].x - sand._points[0].x, 400.0),
			"outro desenho apaga o primeiro e para quando a areia acaba")
	var ball := level.ball.position
	_draw_line([ball.x - 200.0, ball.y, ball.x - 100.0, ball.y, ball.x + 150.0, ball.y])
	_check(sand._points.size() == 2, "a areia não passa por cima da bola")
	_draw_line([-100, 0, 300, 0])
	await _shoot(level, Vector2(100, -200), Vector2.ZERO, 1.2)
	_check(absf(level.ball.position.y + 17.0 + Ball.RADIUS) < 8.0, "a bola se apoia na areia: %.0f" % level.ball.position.y)
	_draw_line([-100, 200, 100, 100])
	_check(sand._points.size() == 2 and sand._points[0].y > 150.0, "depois do chute não se desenha mais")
	level.ball.die()
	await _seconds(0.8)
	_check(sand._points.size() == 2, "a areia continua lá na próxima tentativa")


func test_mechanic_web() -> void:
	var level := await _open_mechanic("web", Vector2(100, -100))
	await _shoot(level, Vector2(-200, -100), Vector2(1500, 0), 0.4)
	_check(level.ball.holder != null and level.ball.linear_velocity == Vector2.ZERO, "a teia segura a bola")
	await _seconds(1.2)
	_check(level.ball.holder == null and absf(level.ball.position.x - 100.0) < 25.0, "e a solta no lugar: %s" % level.ball.position)


func test_mechanic_log() -> void:
	var level := await _open_mechanic("log", Vector2(100, 0), {angle = 30.0})
	await _shoot(level, Vector2(-200, 170), Vector2(900, -560), 0.35)
	_check(level.ball.holder != null and not level.ball.visible, "a bola entra no tronco")
	await _until(func() -> bool: return level.ball.holder == null, 2.0)
	await _seconds(0.05)
	_check(level.ball.position.x > 230.0 and level.ball.linear_velocity.angle_to(Vector2.from_angle(-PI / 6)) < 0.2, "e sai pela outra ponta: %s" % level.ball.position)


func test_mechanic_beehive() -> void:
	var level := await _open_mechanic("beehive", Vector2(100, -100))
	await _shoot(level, Vector2(-100, -100), Vector2(700, -100), 0.4)
	_check(level.get_node("Beehive")._bees.size() == 4, "a colmeia atingida solta abelhas")
	await _until(func() -> bool: return level.attempts < 3, 6.0)
	_check(level.attempts == 2, "e elas matam a bola")
	await _shoot(level, Vector2(-100, -100), Vector2(700, -100), 0.4)
	await _until(func() -> bool: return level.attempts < 2, 6.0)
	_check(level.attempts == 1, "a colmeia continua funcionando com a bola seguinte")


func test_mechanic_frog() -> void:
	var level := await _open_mechanic("frog", Vector2(0, 236))
	var frog: Mechanic = level.get_node("Frog")
	await _shoot(level, Vector2(0, 50), Vector2.ZERO, 1.2)
	_check(level.ball.holder == frog, "o sapo engole a bola e espera")
	_mouse_button(Vector2(400, 300), true)
	await _seconds(0.2)
	_check(level.ball.holder == frog, "segurar só carrega a força")
	_mouse_button(Vector2(400, 300), false)
	var weak := level.ball.linear_velocity.length()
	_check(level.ball.holder == null and level.ball.linear_velocity.y < -200.0, "soltar cospe a bola")
	level.ball.die()
	await _seconds(0.8)
	await _shoot(level, Vector2(0, 50), Vector2.ZERO, 1.0)
	await _act(level, [0.0, "hold", 1.0])
	_check(level.ball.linear_velocity.length() > weak + 300.0, "segurar mais tempo cospe mais forte")


func test_mechanic_clothesline() -> void:
	var level := await _open_mechanic("clothesline", Vector2(100, 100))
	await _shoot(level, Vector2(100, -100), Vector2(0, 700), 0.3)
	_check(level.ball.linear_velocity.y < -300.0, "o varal devolve a bola")


func test_mechanic_gate() -> void:
	var data := LevelData.create_empty()
	data.objects.append(LevelData.new_object("gate", Vector2(300, 150)))
	data.objects.append(LevelData.new_object("button", Vector2(0, 279.5)))
	var other := LevelData.new_object("gate", Vector2(500, 150))
	other.link = 2
	data.objects.append(other)
	var level := await _open_custom(data)
	await _shoot(level, Vector2(100, 240), Vector2(700, 0), 0.6)
	_check(level.ball.position.x < 260.0, "o portão fechado barra a bola")
	await _shoot(level, Vector2(-150, 240), Vector2(500, 0), 1.0)
	_check(level.get_node("Gate")._open and not level.get_node("Gate2")._open, "o botão abre só o portão da ligação dele")
	await _shoot(level, Vector2(100, 240), Vector2(700, 0), 0.4)
	_check(level.ball.position.x > 300.0, "o portão aberto deixa passar")


func test_mechanic_key() -> void:
	var data := LevelData.create_empty()
	for x in [0, 300]:
		data.objects.append(LevelData.new_object("key", Vector2(x, 0)))
	var level := await _open_custom(data)
	var goal: Goal = level.get_node("Goal")
	_check(goal.is_locked(), "a fase com chave começa com o gol trancado")
	await _shoot(level, Vector2(400, 200), Vector2(900, 0), 0.5)
	_check(not level.finished and level.ball.position.x < 650.0, "o gol trancado devolve a bola")
	await _shoot(level, Vector2(-150, 0), Vector2(1000, 0), 0.2)
	_check(goal.is_locked(), "falta uma chave")
	await _shoot(level, Vector2(150, 0), Vector2(1000, 0), 0.2)
	_check(not goal.is_locked(), "a última chave abre o gol")
	level.ball.die()
	await _seconds(0.8)
	_check(goal.is_locked() and level.get_node("Key")._sprite.modulate.a == 1.0, "a bola nova precisa pegar as chaves de novo")
	await _shoot(level, Vector2(-150, 0), Vector2(1000, 0), 0.2)
	await _shoot(level, Vector2(150, 0), Vector2(1000, 0), 0.2)
	await _shoot(level, Vector2(400, 200), Vector2(900, 0), 0.5)
	_check(level.finished, "com as chaves, o gol vale")


func test_mechanic_cart() -> void:
	var level := await _open_mechanic("cart", Vector2(0, 260))
	await _shoot(level, Vector2(0, 80), Vector2.ZERO, 1.6)
	_check(level.get_node("Cart")._body.position.x > 200.0, "a carroça anda quando atingida")


func test_mechanic_bridge() -> void:
	var level := await _open_mechanic("bridge", Vector2(100, 50))
	await _shoot(level, Vector2(100, -80), Vector2.ZERO, 0.6)
	_check(level.ball.position.y < 10.0, "a ponte segura por um instante")
	await _seconds(0.8)
	_check(level.ball.position.y > 100.0, "e cai depois do toque")


func test_mechanic_updraft() -> void:
	var level := await _open_mechanic("updraft", Vector2(100, 280))
	await _shoot(level, Vector2(100, 200), Vector2.ZERO, 0.7)
	_check(level.ball.position.y < 50.0, "a corrente de ar levanta a bola")


func test_mechanic_mine_cart() -> void:
	var level := await _open_mechanic("mine_cart", Vector2(-200, 249))
	await _shoot(level, Vector2(-200, 50), Vector2.ZERO, 0.8)
	_check(level.ball.holder != null, "a bola cai no carrinho")
	await _until(func() -> bool: return level.ball.holder == null, 3.0)
	_check(level.ball.position.x > 350.0 and level.ball.linear_velocity.x > 300.0, "que a leva até o fim do trilho")


func test_mechanic_detonator() -> void:
	var data := LevelData.create_empty()
	for i in 2:
		data.objects.append(LevelData.new_object("detonator", Vector2(-200 + 400 * i, 243)).merged({link = i + 1}, true))
	data.objects.append(LevelData.new_object("crate", Vector2(320, 250)))
	var level := await _open_custom(data)
	var bombs := level.get_children().filter(func(node: Node) -> bool: return node is Mechanic)
	await _shoot(level, Vector2(-200, 100), Vector2.ZERO, 0.1)
	await _click(Vector2(400, 300))
	_check(level.ball.linear_velocity.y < -700.0 and level.attempts == 3, "o toque explode a dinamite e joga a bola")
	_check(bombs[0]._exploded and not bombs[1]._exploded, "um toque explode só a primeira")
	await _seconds(0.1)
	var before := level.ball.linear_velocity
	await _click(Vector2(400, 300))
	_check(bombs[1]._exploded and level.ball.linear_velocity.x == before.x, "longe da bola, a segunda não a empurra")
	await _seconds(0.4)
	_check(level.get_node("Crate").position.x > 350.0, "mas empurra a caixa")
	level.ball.die()
	await _seconds(0.8)
	_check(not bombs[0]._exploded and not bombs[1]._exploded, "a bola nova encontra as duas de novo")


func test_mechanic_breeze() -> void:
	var level := await _open_mechanic("breeze", Vector2(100, 100))
	var breeze: Mechanic = level.get_node("Breeze")
	await _until(func() -> bool: return fmod(breeze.time, 3.2) < 0.1, 4.0)
	await _shoot(level, Vector2(100, 50), Vector2.ZERO, 0.3)
	_check(level.ball.linear_velocity.x > 200.0, "a brisa sopra para a direita")
	await _until(func() -> bool: return fmod(breeze.time, 3.2) > 1.65, 4.0)
	await _shoot(level, Vector2(100, 50), Vector2.ZERO, 0.3)
	_check(level.ball.linear_velocity.x < -200.0, "e depois para a esquerda")


func test_mechanic_gong() -> void:
	var data := LevelData.create_empty()
	data.objects.append(LevelData.new_object("gong", Vector2(100, -100)))
	data.objects.append(LevelData.new_object("saw", Vector2(500, -200)))
	var level := await _open_custom(data)
	var saw: Node2D = level.get_node("Saw")
	await _shoot(level, Vector2(-100, -100), Vector2(1200, -100), 0.3)
	var stopped := saw.position
	await _seconds(0.5)
	_check(saw.position == stopped, "o gongo para a serra")
	await _seconds(3.0)
	_check(saw.position != stopped, "que depois volta a andar")


func test_mechanic_hourglass() -> void:
	var level := await _open_mechanic("hourglass", Vector2(0, -100))
	await _shoot(level, Vector2(-250, -100), Vector2(1000, -100), 0.4)
	_check(level.ball.can_rekick and Engine.time_scale < 0.1, "a ampulheta quase para o tempo")
	var start := level.ball.position
	await _seconds(0.5)
	_check(level.ball.position.distance_to(start) < 60.0, "a bola fica quase parada")
	await _click(Vector2(100, 100))
	_check(level.attempts == 3, "tocar longe da bola não desiste do chute")
	_press_escape()
	_check(is_equal_approx(Engine.time_scale, 1.0), "a pausa anima na velocidade normal")
	await _seconds(0.6)
	_press_escape()
	_check(Engine.time_scale < 0.1, "e o tempo volta a quase parar depois dela")
	await _kick(level, 90.0, 0.6)
	await _seconds(0.1)
	_check(Engine.time_scale == 1.0 and level.ball.linear_velocity.y < -900.0 and absf(level.ball.linear_velocity.x) < 50.0,
			"o segundo chute troca a direção e solta o tempo")
	await _click_control("Hud/TopBar/ResetButton")
	_check(level.attempts == 2, "depois dele, o botão desiste do chute")
	await _seconds(0.8)
	await _shoot(level, Vector2(-250, -100), Vector2(1000, -100), 4.6)
	_check(Engine.time_scale == 1.0 and not level.ball.can_rekick, "sem o chute, o tempo volta sozinho")
	await _shoot(level, Vector2(-250, 0), Vector2.ZERO, 0.1)
	level.ball.die()
	await _seconds(0.8)
	await _shoot(level, Vector2(-250, -100), Vector2(1000, -100), 0.4)
	await _open(MENU)
	_check(Engine.time_scale == 1.0, "sair da fase solta o tempo")


func test_mechanic_paper_door() -> void:
	var level := await _open_mechanic("paper_door", Vector2(100, 150))
	await _shoot(level, Vector2(-100, 200), Vector2(500, 0), 0.4)
	_check(level.ball.position.x < 60.0, "chute fraco não rasga o papel")
	await _shoot(level, Vector2(-100, 200), Vector2(1400, 0), 0.3)
	_check(level.ball.position.x > 200.0, "chute forte rasga e segue: %s" % level.ball.position)


func test_mechanic_elephant() -> void:
	var level := await _open_mechanic("elephant", Vector2(200, 200))
	await _shoot(level, Vector2(-120, 200), Vector2(200, -100), 0.5)
	_check(level.ball.holder != null, "o elefante suga a bola")
	await _until(func() -> bool: return level.ball.holder == null, 2.0)
	_check(level.ball.linear_velocity.y < -700.0, "e a cospe")


func test_mechanic_stampede() -> void:
	var level := await _open_mechanic("stampede", Vector2(100, 251))
	await _shoot(level, Vector2(100, 250), Vector2.ZERO, 0.1)
	await _until(func() -> bool: return level.attempts < 3, 5.0)
	_check(level.attempts == 2, "a manada atropela a bola")


func test_mechanic_stampede_never_vanishes() -> void:
	var level := await _open_mechanic("stampede", Vector2(100, 251))
	var herd: Node2D = level.get_node("Stampede")._body
	var last := herd.position.x
	var biggest_step := 0.0
	var always_visible := true
	var ends := [last, last]
	for i in 540:
		await get_tree().physics_frame
		biggest_step = maxf(biggest_step, absf(herd.position.x - last))
		last = herd.position.x
		always_visible = always_visible and herd.visible
		ends = [minf(ends[0], last), maxf(ends[1], last)]
	_check(always_visible, "a manada fica sempre à vista")
	_check(biggest_step < 40.0, "e não salta de um lado para o outro: %s" % biggest_step)
	_check(ends[0] < -400.0 and ends[1] > 400.0, "e percorre o caminho todo: %s" % [ends])


func test_mechanic_giraffe() -> void:
	var level := await _open_mechanic("giraffe", Vector2(100, 140))
	var neck: Node2D = level.get_node("Giraffe")._body
	var turns := [INF, -INF]
	for i in 420:
		await get_tree().physics_frame
		turns = [minf(turns[0], neck.rotation), maxf(turns[1], neck.rotation)]
	_check(turns[0] < -0.7 and turns[1] > 0.3, "o pescoço sobe e desce: %s" % [turns])
	await _shoot(level, neck.global_position + Vector2.from_angle(neck.rotation) * 130 + Vector2(0, -120), Vector2.ZERO, 0.4)
	_check(level.ball.position.y < 200.0, "e segura a bola")


func test_mechanic_ostrich() -> void:
	var data := LevelData.create_empty()
	data.objects.append(LevelData.new_object("ostrich", Vector2(-400, 218)).merged({range = 800.0}, true))
	data.terrain[Vector2i(1, 2)] = Terrain.BLOCK
	var level := await _open_custom(data)
	var ostrich: Mechanic = level.get_node("Ostrich")
	await _shoot(level, Vector2(-400, 0), Vector2.ZERO, 0.6)
	_check(level.ball.holder == ostrich, "a bola cai nas costas da avestruz")
	await _until(func() -> bool: return level.ball.holder == null, 3.0)
	_check(ostrich._run.x < 500.0 and level.ball.linear_velocity.x < 0.0, "ela joga a bola para trás ao bater na parede")
	level.ball.die()
	await _seconds(0.8)
	_check(ostrich._run == Vector2.ZERO, "ela volta para o começo com a bola nova")
	await _shoot(level, Vector2(-400, 0), Vector2.ZERO, 0.3)
	await _until(func() -> bool: return ostrich._run.x > 300.0, 3.0)
	await _click(Vector2(400, 300))
	await _seconds(0.2)
	_check(ostrich._run.y < -100.0, "o toque faz pular")
	await _until(func() -> bool: return level.ball.holder == null, 3.0)
	_check(ostrich._run.x >= 800.0 and level.ball.linear_velocity.x > 500.0, "no fim do percurso ela joga a bola para a frente")


func test_mechanic_leaf_pile() -> void:
	var level := await _open_mechanic("leaf_pile", Vector2(100, 254))
	await _shoot(level, Vector2(-150, 200), Vector2(1200, 0), 0.6)
	_check(level.ball.linear_velocity.x < 350.0, "as folhas freiam a bola: %s" % level.ball.linear_velocity)


func test_mechanic_leaf_whirl() -> void:
	var level := await _open_mechanic("leaf_whirl", Vector2(100, 0))
	await _shoot(level, Vector2(-100, 0), Vector2(900, 0), 0.4)
	_check(level.ball.holder != null, "o redemoinho pega a bola")
	await _until(func() -> bool: return level.ball.holder == null, 2.0)
	_check(level.ball.linear_velocity.angle_to(Vector2(1, -1)) < 0.1 and level.ball.linear_velocity.length() > 900.0, "e a arremessa")


func test_mechanic_dry_branch() -> void:
	var level := await _open_mechanic("dry_branch", Vector2(100, 0))
	await _shoot(level, Vector2(150, -120), Vector2.ZERO, 1.0)
	_check(level.get_node("DryBranch")._body.rotation > 0.5, "o galho quebra e vira rampa")
	_check(level.ball.linear_velocity.x > 100.0, "e a bola desce por ele")


func test_mechanic_glider() -> void:
	var level := await _open_mechanic("glider", Vector2(0, -300))
	var leaf: Mechanic = level.get_node("Glider")
	await _shoot(level, Vector2(-150, -300), Vector2(600, 0), 0.4)
	_check(leaf._taken and level.ball.holder == null, "a bola leva a folha sem parar")
	_mouse_button(Vector2(400, 300), true)
	await _seconds(0.4)
	_check(level.ball.linear_velocity.y < 90.0 and level.ball.linear_velocity.x > 500.0, "segurar o dedo faz planar")
	_mouse_button(Vector2(400, 300), false)
	await _seconds(0.2)
	_check(level.ball.linear_velocity.y > 200.0, "soltar faz cair")
	await _shoot(level, Vector2(-800, -450), Vector2.ZERO, 0.05)
	_mouse_button(Vector2(400, 300), true)
	await _seconds(2.8)
	_check(leaf._left <= 0.0 and level.ball.linear_velocity.y > 90.0, "a folha acaba depois de um tempo")
	_mouse_button(Vector2(400, 300), false)


func test_mechanic_keeper() -> void:
	var level := await _open_mechanic("keeper", Vector2(100, 215))
	var keeper: Node2D = level.get_node("Keeper")._body
	var start := keeper.position.x
	await _seconds(0.5)
	_check(absf(keeper.position.x - start) > 30.0, "o goleiro vai e vem")
	await _shoot(level, keeper.global_position + Vector2(-250, 0), Vector2(1200, 0), 0.25)
	_check(level.ball.linear_velocity.x < -300.0, "e defende")


func test_mechanic_barrier() -> void:
	var level := await _open_mechanic("barrier", Vector2(100, 210))
	var barrier: Node2D = level.get_node("Barrier")._body
	var top := 0.0
	for i in 200:
		await get_tree().physics_frame
		top = minf(top, barrier.position.y)
	_check(top < -120.0, "a barreira pula")


func test_mechanic_target() -> void:
	var data := LevelData.create_empty()
	for i in 2:
		data.objects.append(LevelData.new_object("target", Vector2(300 * i, 0)).merged({link = i + 1}, true))
	var level := await _open_custom(data)
	var goal: Goal = level.get_node("Goal")
	var first: Mechanic = level.get_node("Target")
	var second: Mechanic = level.get_node("Target2")
	_check(goal.is_locked(), "a fase com alvos começa com o gol trancado")
	await _shoot(level, Vector2(150, 0), Vector2(1000, 0), 0.2)
	_check(not second.lit, "o alvo 2 não vale antes do 1")
	await _shoot(level, Vector2(-150, 0), Vector2(1000, 0), 0.15)
	_check(first.lit and goal.is_locked(), "o alvo 1 acende e ainda falta o 2")
	await _seconds(0.3)
	_check(second.lit and not goal.is_locked(), "na ordem, o gol abre")
	level.ball.die()
	await _seconds(0.8)
	_check(not first.lit and not second.lit and goal.is_locked(), "a bola nova começa do zero")


func test_mechanic_goal_rail() -> void:
	var level := await _open_mechanic("goal_rail", Vector2(700, 0))
	var goal: Node2D = level.get_node("Goal")
	var before := goal.position.y
	await _seconds(0.7)
	_check(absf(goal.position.y - before) > 40.0, "o gol muda de lugar")


func test_mechanic_vine() -> void:
	var level := await _open_mechanic("vine", Vector2(100, -300))
	await _shoot(level, Vector2(-150, 60), Vector2(900, -200), 0.35)
	_check(level.ball.holder != null, "a bola agarra o cipó")
	await _until(func() -> bool: return level.ball.holder == null, 2.0)
	_check(level.ball.position.x > 200.0 and level.ball.linear_velocity.y < -300.0, "e é solta do outro lado: %s" % level.ball.position)


func test_mechanic_liana() -> void:
	var level := await _open_mechanic("liana", Vector2(0, -400))
	var liana: Mechanic = level.get_node("Liana")
	await _shoot(level, Vector2(-250, -50), Vector2(900, -100), 0.5)
	_check(level.ball.holder == liana, "a bola agarra a argola")
	await _seconds(3.0)
	_check(level.ball.holder == liana, "e balança até o toque")
	var next := level.ball.position
	await _seconds(1.0 / FPS)
	var way := level.ball.position - next
	await _click(Vector2(400, 300))
	_check(level.ball.holder == null and level.ball.linear_velocity.normalized().dot(way.normalized()) > 0.9,
			"o toque solta a bola na direção do balanço")


func test_mechanic_beaver() -> void:
	var level := await _open_mechanic("beaver", Vector2(100, 185))
	var beaver: Mechanic = level.get_node("Beaver")
	var standing := func() -> int: return beaver._blocks.filter(func(block: Node2D) -> bool: return block.visible).size()
	await _until(func() -> bool: return standing.call() == 0, 6.0)
	await _until(func() -> bool: return standing.call() == 3, 6.0)
	_check(standing.call() == 3, "o castor constrói o muro")
	await _shoot(level, Vector2(-50, 200), Vector2(700, 0), 0.3)
	_check(level.ball.position.x < 100.0, "que barra a bola")
	await _until(func() -> bool: return standing.call() == 0, 6.0)
	_check(standing.call() == 0, "e depois o derruba")


func test_mechanic_fireflies() -> void:
	var level := await _open_mechanic("fireflies", Vector2(100, 50))
	var platform: Mechanic = level.get_node("Fireflies")
	await _until(func() -> bool: return platform._sprite.modulate.a < 0.1, 3.0)
	_check(platform._sprite.modulate.a < 0.1, "a plataforma some no escuro")
	await _shoot(level, Vector2(100, -80), Vector2.ZERO, 0.6)
	_check(level.ball.position.y < 10.0, "mas continua sólida")
	await _until(func() -> bool: return platform._sprite.modulate.a > 0.9, 3.0)
	_check(platform._sprite.modulate.a > 0.9, "e os vaga-lumes a revelam")


func test_mechanic_quicksand() -> void:
	var data := LevelData.create_empty()
	for column in range(0, 3):
		data.set_terrain(Vector2i(column, 3), "")
	data.objects.append(LevelData.new_object("quicksand", Vector2(150, 350)))
	var level := await _open_custom(data)
	await _shoot(level, Vector2(150, 200), Vector2(200, 0), 1.0)
	_check(level.attempts == 3 and level.ball.linear_velocity.length() < 120.0, "a areia segura e afunda devagar")
	await _until(func() -> bool: return level.attempts < 3, 3.0)
	_check(level.attempts == 2, "até engolir a bola")


func test_mechanic_mirage() -> void:
	var level := await _open_mechanic("mirage", Vector2(100, 169))
	await _shoot(level, Vector2(-150, 200), Vector2(800, 0), 0.7)
	_check(not level.finished and level.ball.position.x > 200.0, "o gol falso não vale nem segura a bola")
	_check(level.get_node("Mirage")._sprite.modulate.a < 0.4, "e se desfaz")


func test_mechanic_cactus() -> void:
	var level := await _open_mechanic("cactus", Vector2(100, -100))
	await _shoot(level, Vector2(-100, -100), Vector2(1200, -50), 0.5)
	_check(level.ball.freeze and not level.ball.kicked and level.attempts == 3, "o cacto prende a bola")
	await _kick(level, 20.0, 0.8)
	await _seconds(0.3)
	_check(level.ball.kicked and level.ball.position.x > 300.0, "que pode ser chutada dali")


func test_mechanic_carpet() -> void:
	var level := await _open_mechanic("carpet", Vector2(0, 100), {range = 600.0})
	var carpet: Mechanic = level.get_node("Carpet")
	await _shoot(level, Vector2(0, -50), Vector2.ZERO, 0.6)
	_check(level.ball.holder == carpet, "a bola pousa no tapete")
	var start := level.ball.position
	var to_screen := get_viewport().get_canvas_transform()
	_mouse_button(to_screen * Vector2(300, -200), true)
	await _seconds(0.5)
	_check(level.ball.position.x > start.x + 60.0 and level.ball.position.y < start.y - 40.0, "e vai para onde está o dedo")
	_mouse_motion(to_screen * Vector2(-300, 0))
	await _seconds(0.6)
	_check(carpet._velocity.x < -200.0, "e muda de rumo quando ele se move")
	_mouse_button(to_screen * Vector2(-300, 0), false)
	await _seconds(0.7)
	_check(level.ball.holder == carpet and carpet._velocity.length() < 10.0, "sem o dedo, ele para no ar")
	await _until(func() -> bool: return level.ball.holder == null, 8.0)
	_check(level.ball.holder == null, "a magia acaba e a bola cai")


func test_mechanic_ghost() -> void:
	var level := await _open_mechanic("ghost", Vector2(100, 200))
	var ghost: Mechanic = level.get_node("Ghost")
	await _until(func() -> bool: return not ghost._solid, 3.0)
	await _shoot(level, Vector2(-100, 200), Vector2(1000, 0), 0.3)
	_check(level.ball.position.x > 180.0, "sumido, o fantasma deixa passar")
	await _until(func() -> bool: return ghost._solid, 3.0)
	await _shoot(level, Vector2(-100, 200), Vector2(1000, 0), 0.3)
	_check(level.ball.position.x < 20.0, "visível, ele bloqueia")


func test_mechanic_zombie_hand() -> void:
	var level := await _open_mechanic("zombie_hand", Vector2(100, 228))
	await _shoot(level, Vector2(-100, 200), Vector2(1200, 0), 0.4)
	_check(level.attempts == 3 and level.ball.position.x > 250.0, "a mão não pega a bola rápida")
	await _shoot(level, Vector2(-50, 230), Vector2(350, 0), 0.6)
	_check(level.ball.holder != null, "mas agarra a lenta")
	await _until(func() -> bool: return level.attempts < 3, 2.0)
	_check(level.attempts == 2, "e a leva embora")


func test_mechanic_tombstone() -> void:
	var level := await _open_pair("tombstone", Vector2(-100, 220), Vector2(400, -100))
	await _shoot(level, Vector2(-300, 220), Vector2(1000, 0), 0.3)
	_check(level.ball.position.x > 400.0 and level.ball.position.y < 0.0, "a lápide leva à outra")
	_check(level.ball.linear_velocity.x > 900.0, "na mesma direção")


func test_mechanic_ghost_potion() -> void:
	var data := LevelData.create_empty()
	for y in [0, 1, 2]:
		data.terrain[Vector2i(2, y)] = Terrain.BLOCK
	for x in [-200, 0]:
		data.objects.append(LevelData.new_object("ghost_potion", Vector2(x, 100)))
	var level := await _open_custom(data)
	var potions := level.get_children().filter(func(node: Node) -> bool: return node is Mechanic)
	await _shoot(level, Vector2(-400, 100), Vector2(1400, -250), 0.33)
	_check(potions[0]._charged and potions[1]._charged, "a bola pega as duas poções")
	await _click(Vector2(400, 300))
	_check(not potions[0]._charged and potions[1]._charged, "um toque gasta uma só")
	await _seconds(0.25)
	_check(level.ball.position.x > 330.0, "a bola atravessa a parede: %.0f" % level.ball.position.x)
	await _shoot(level, Vector2(0, 0), Vector2.ZERO, 1.2)
	_check(level.ball.collision_mask == 1 and level.ball.position.y < 260.0, "depois do efeito ela volta a ser sólida")
	level.ball.die()
	await _seconds(0.8)
	_check(not potions[1]._charged and not potions[1]._taken, "a bola nova precisa pegar as poções de novo")


func test_mechanic_plant() -> void:
	var level := await _open_mechanic("plant", Vector2(100, 206))
	await _shoot(level, Vector2(-100, 200), Vector2(1000, 0), 0.3)
	_check(level.ball.holder != null, "a planta engole a bola")
	await _until(func() -> bool: return level.ball.holder == null, 2.0)
	_check(level.ball.linear_velocity.x < -900.0, "e cospe para trás")


func test_mechanic_monkey() -> void:
	var level := await _open_mechanic("monkey", Vector2(100, -100))
	var monkey: Mechanic = level.get_node("Monkey")
	await _shoot(level, monkey._area.global_position, Vector2.ZERO, 0.1)
	_check(level.ball.holder == monkey, "o macaco pega a bola")
	await _until(func() -> bool: return level.ball.holder == null, 2.0)
	_check(level.ball.linear_velocity.y < -200.0, "e a joga de volta: %s" % level.ball.linear_velocity)
	level = await _open_mechanic("monkey", Vector2(100, -100), {"range": 200, "speed": 1000})
	monkey = level.get_node("Monkey")
	var start: float = monkey._area.position.x
	await _seconds(0.5)
	_check(absf(monkey._area.position.x - start) < 100.0, "balança devagar mesmo com arremesso forte")


func test_mechanic_waterfall() -> void:
	var level := await _open_mechanic("waterfall", Vector2(100, -300))
	await _shoot(level, Vector2(0, -100), Vector2(500, 0), 0.25)
	_check(level.ball.linear_velocity.y > 400.0, "a cachoeira empurra para baixo")
	for reach in [500.0, 700.0]:
		level = await _open_mechanic("waterfall", Vector2(100, -500), {range = reach})
		var pieces: Array = level.get_node("Waterfall").find_children("*", "Sprite2D", true, false)
		_check(pieces.size() == 3, "a cachoeira tem topo, água e espuma")
		_check(pieces.all(func(piece: Sprite2D) -> bool: return is_equal_approx(piece.scale.x, piece.scale.y)),
				"com alcance %d, a cachoeira não estica" % reach)


func test_mechanic_totem() -> void:
	var level := await _open_mechanic("totem", Vector2(0, 0))
	var totem: Mechanic = level.get_node("Totem")
	await _shoot(level, Vector2(-300, 0), Vector2(1200, -150), 0.35)
	_check(level.ball.linear_velocity.y < -500.0, "inclinada para cima, a prancha manda a bola para o alto")
	await _click(Vector2(400, 300))
	await _seconds(0.3)
	_check(absf(angle_difference(totem._body.rotation, deg_to_rad(45.0))) < 0.05, "o toque gira 90 graus")
	await _shoot(level, Vector2(-300, 0), Vector2(1200, -150), 0.35)
	_check(level.ball.linear_velocity.y > 500.0, "e a bola passa a descer")
	level.ball.die()
	await _seconds(0.8)
	_check(absf(angle_difference(totem._body.rotation, deg_to_rad(-45.0))) < 0.05, "com a bola nova, a prancha volta ao começo")


func test_mechanic_ice() -> void:
	var level := await _open_mechanic("ice", Vector2(100, 275), {})
	await _shoot(level, Vector2(-30, 195), Vector2(300, 0), 0.5)
	_check(level.ball.linear_velocity.x > 450.0, "a bola dispara no gelo: %s" % level.ball.linear_velocity)


func test_mechanic_ice_block() -> void:
	var data := LevelData.create_empty()
	for y in [150, 250]:
		data.objects.append(LevelData.new_object("ice_block", Vector2(200, y)))
	var level := await _open_custom(data)
	var blocks := level.get_children().filter(func(node: Node) -> bool: return node is Mechanic)
	await _shoot(level, Vector2(200, 0), Vector2.ZERO, 1.5)
	_check(absf(level.ball.position.y - 50.0) < 8.0, "a bola se apoia no gelo")
	await _click(Vector2(100, 100))
	_check(not blocks[0]._melted and level.attempts == 3, "tocar fora dele não derrete")
	await _act(level, [0.0, "tap", 200, 195])
	_check(blocks[0]._melted and not blocks[1]._melted, "tocar entre dois derrete só o mais perto")
	await _seconds(0.8)
	_check(absf(level.ball.position.y - 150.0) < 8.0, "a bola desce para o de baixo: %.0f" % level.ball.position.y)
	level.ball.die()
	await _seconds(0.8)
	_check(not blocks[0]._melted and blocks[0]._sprite.modulate.a == 1.0, "o gelo volta com a bola nova")


func test_mechanic_snow_patch() -> void:
	var level := await _open_mechanic("snow_patch", Vector2(100, 270))
	await _shoot(level, Vector2(-120, 245), Vector2(800, 0), 0.6)
	_check(level.ball.mass > 1.3 and level.ball.get_node("Shape").shape.radius > 55.0, "a bola cresce na neve: %.2f" % level.ball.mass)
	level.ball.die()
	await _seconds(0.8)
	_check(is_equal_approx(level.ball.get_node("Shape").shape.radius, Ball.RADIUS), "a bola nova tem o tamanho normal")


func test_mechanic_stalactite() -> void:
	var level := await _open_mechanic("stalactite", Vector2(100, -300))
	await _seconds(0.5)
	_check(level.get_node("Stalactite")._body.position == Vector2.ZERO, "a estalactite espera")
	await _shoot(level, Vector2(100, 240), Vector2.ZERO, 1.2)
	_check(level.attempts == 2, "e cai em quem passa embaixo")


func test_mechanic_traffic_light() -> void:
	var level := await _open_mechanic("traffic_light", Vector2(100, 170))
	var light: Mechanic = level.get_node("TrafficLight")
	await _until(func() -> bool: return not light._solid, 3.0)
	await _seconds(0.1)
	await _shoot(level, Vector2(-50, 240), Vector2(1000, 0), 0.3)
	_check(level.ball.position.x > 180.0, "no verde a bola passa")
	await _until(func() -> bool: return light._solid, 3.0)
	await _seconds(0.1)
	await _shoot(level, Vector2(-50, 240), Vector2(1000, 0), 0.3)
	_check(level.ball.position.x < 80.0, "no vermelho ela para")


func test_mechanic_elevator() -> void:
	var level := await _open_mechanic("elevator", Vector2(100, 50))
	var elevator: Mechanic = level.get_node("Elevator")
	await _until(func() -> bool: return elevator._body.position.y > 170.0, 5.0)
	await _shoot(level, elevator._body.global_position + Vector2(0, -60), Vector2.ZERO, 0.4)
	var low := level.ball.position.y
	await _seconds(1.5)
	_check(level.ball.position.y < low - 150.0, "o elevador sobe com a bola: %.0f" % (low - level.ball.position.y))


func test_mechanic_spring() -> void:
	var level := await _open_mechanic("spring", Vector2(0, 255))
	var spring: Mechanic = level.get_node("Spring")
	_drag(spring._body.global_position, Vector2(200, 0))
	_check(is_equal_approx(spring._body.position.x, 200.0) and spring._body.position.y == 0.0, "a mola corre só pelo trilho")
	_drag(spring._body.global_position, Vector2(900, 255))
	_check(spring._body.position.x == 500.0, "e para no fim dele")
	_check(level.attempts == 3 and not level.ball.kicked, "arrastar não chuta nem gasta a bola")
	await _shoot(level, Vector2(500, 0), Vector2(0, 100), 0.6)
	_check(level.ball.linear_velocity.y < -500.0, "a mola lança a bola para cima")
	_drag(spring._body.global_position, Vector2(0, 255))
	_check(spring._body.position.x == 500.0 and level.attempts == 3, "depois do chute ela não se move mais")
	await _click_control("Hud/TopBar/ResetButton")
	await _seconds(0.8)
	_check(spring._body.position.x == 500.0, "a bola nova encontra a mola onde ela ficou")


func test_mechanic_hydrant() -> void:
	var level := await _open_mechanic("hydrant", Vector2(100, 243))
	var hydrant: Mechanic = level.get_node("Hydrant")
	await _until(func() -> bool: return not hydrant.is_blowing(), 3.0)
	await _until(func() -> bool: return hydrant.is_blowing(), 3.0)
	await _shoot(level, Vector2(100, 150), Vector2.ZERO, 0.5)
	_check(level.ball.position.y < 50.0, "o jato levanta a bola")


func test_mechanic_catapult() -> void:
	var level := await _open_mechanic("catapult", Vector2(0, 236))
	await _shoot(level, Vector2(0, 50), Vector2.ZERO, 0.6)
	_check(level.ball.holder != null, "a bola cai na catapulta")
	await _until(func() -> bool: return level.ball.holder == null, 2.0)
	_check(level.ball.linear_velocity.length() > 1200.0 and level.ball.linear_velocity.x > 0.0, "e voa longe")


func test_mechanic_cannon() -> void:
	var level := await _open_mechanic("cannon", Vector2(0, 215))
	await _shoot(level, Vector2(-300, 185), Vector2(900, 0), 1.0)
	var cannon: Mechanic = level.get_node("Cannon")
	_check(level.ball.holder == cannon and cannon._hint.visible, "o canhão engole a bola e espera")
	await _seconds(1.0)
	_check(level.ball.holder == cannon, "e não dispara sozinho")
	var aim := Vector2.from_angle(cannon._barrel.global_rotation)
	await _click(Vector2(400, 300))
	_check(level.attempts == 3 and level.ball.holder == null, "o toque dispara o canhão")
	_check(level.ball.linear_velocity.normalized().dot(aim) > 0.99, "a bola sai na direção do cano")
	await _seconds(0.1)
	await _click(Vector2(400, 300))
	_check(level.attempts == 3, "no ar, o toque não faz nada")
	await _click_control("Hud/TopBar/ResetButton")
	_check(level.attempts == 2, "e o botão reinicia a bola")
	await _seconds(0.8)
	await _shoot(level, Vector2(-300, 185), Vector2(900, 0), 1.0)
	_check(level.ball.holder == cannon, "a bola nova entra no canhão")
	await _click_control("Hud/TopBar/ResetButton")
	_check(level.attempts == 1, "o botão também vale com a bola no canhão")
	await _seconds(0.8)
	_check(level.ball.holder == null and not cannon._hint.visible, "e o canhão fica livre")
	_check(level.get_node("Hud/TopBar/ResetButton").disabled, "antes do chute, o botão fica desligado")


func test_mechanic_drawbridge() -> void:
	var data := LevelData.create_empty()
	data.objects.append(LevelData.new_object("drawbridge", Vector2(100, 140)))
	data.objects.append(LevelData.new_object("button", Vector2(-200, 279.5)))
	var level := await _open_custom(data)
	var bridge: Node2D = level.get_node("Drawbridge")._body
	_check(bridge.rotation < -1.5, "a ponte começa em pé")
	await _shoot(level, Vector2(-350, 240), Vector2(600, 0), 1.2)
	_check(absf(bridge.rotation) < 0.01, "o botão baixa a ponte")


func test_mechanic_shield() -> void:
	var level := await _open_mechanic("shield", Vector2(100, 0))
	await _shoot(level, Vector2(-100, 0), Vector2(1200, -50), 0.3)
	_check(level.ball.position.x < 100.0, "o escudo barra pela frente: %s" % level.ball.position)
	await _shoot(level, Vector2(300, 0), Vector2(-1200, -50), 0.3)
	_check(level.ball.position.x < 0.0, "e deixa passar por trás: %s" % level.ball.position)


func test_mechanic_crystal() -> void:
	var level := await _open_mechanic("crystal", Vector2(100, 0))
	level.ball.gravity_scale = 0.0
	await _shoot(level, Vector2(-100, 10), Vector2(1000, 0), 0.3)
	_check(level.ball.linear_velocity.length() > 950.0 and absf(level.ball.linear_velocity.x) < 60.0, "o cristal desvia em 90 graus: %s" % level.ball.linear_velocity)


func test_mechanic_darkness() -> void:
	var level := await _open_mechanic("darkness", Vector2(100, -300))
	var dark: Polygon2D = level.get_node("Darkness")._dark
	await _shoot(level, Vector2(200, 100), Vector2.ZERO, 0.1)
	_check(dark.material.get_shader_parameter("center").distance_to(level.ball.position) < 5.0, "a luz segue a bola")


func test_mechanic_bats() -> void:
	var level := await _open_mechanic("bats", Vector2(100, 0))
	var bats: Mechanic = level.get_node("Bats")
	await _shoot(level, bats._area.global_position + Vector2(-150, 0), Vector2(1000, 0), 0.2)
	_check(level.ball.linear_velocity.y < -300.0, "os morcegos desviam a bola: %s" % level.ball.linear_velocity)


func test_mechanic_magnet() -> void:
	var level := await _open_mechanic("magnet", Vector2(0, -150))
	await _shoot(level, Vector2(200, 100), Vector2.ZERO, 0.3)
	_check(level.ball.linear_velocity.x == 0.0, "sem o dedo, o ímã não puxa")
	_mouse_button(Vector2(400, 300), true)
	await _seconds(1.5)
	_check(level.ball.position.distance_to(Vector2(0, -150)) < 80.0, "segurar o dedo puxa a bola e a mantém no ímã")
	_press_escape()
	await _seconds(0.6)
	_press_escape()
	await _seconds(0.6)
	_check(level.ball.position.y > 0.0, "a pausa conta como soltar o dedo")
	await _shoot(level, Vector2(700, -200), Vector2.ZERO, 0.0)
	_mouse_button(Vector2(400, 300), true)
	await _seconds(0.3)
	_check(level.ball.linear_velocity.x == 0.0, "longe dele, o dedo não faz nada")
	_mouse_button(Vector2(400, 300), false)


func test_mechanic_geyser() -> void:
	var level := await _open_mechanic("geyser", Vector2(100, 267))
	var geyser: Mechanic = level.get_node("Geyser")
	await _until(func() -> bool: return geyser.is_blowing(), 3.0)
	await _shoot(level, Vector2(100, 200), Vector2.ZERO, 0.4)
	_check(level.ball.position.y < 0.0, "o gêiser lança a bola")


func test_mechanic_vent() -> void:
	var level := await _open_mechanic("vent", Vector2(100, 262))
	var vent: Mechanic = level.get_node("Vent")
	await _shoot(level, Vector2(100, 0), Vector2.ZERO, 0.4)
	_check(not vent.is_blowing() and level.ball.linear_velocity.y > 100.0, "o gêiser espera o toque")
	await _click(Vector2(400, 300))
	await _seconds(0.2)
	_check(vent.is_blowing() and level.ball.linear_velocity.y < -500.0, "o toque solta o jato")
	await _seconds(0.4)
	await _click(Vector2(400, 300))
	_check(not vent.is_blowing(), "ele precisa de um tempo entre os jatos")
	await _seconds(0.5)
	await _click(Vector2(400, 300))
	_check(vent.is_blowing(), "e depois funciona de novo")


func test_mechanic_lava() -> void:
	var level := await _open_mechanic("lava", Vector2(0, 450), {range = 420.0, speed = 200.0})
	var lava: Node2D = level.get_node("Lava")._body
	var start := lava.global_position.y
	await _seconds(0.5)
	_check(lava.global_position.y == start, "a lava espera o chute")
	await _shoot(level, Vector2(0, 240), Vector2.ZERO, 0.2)
	_check(lava.global_position.y < start, "e sobe com a bola em jogo")
	await _until(func() -> bool: return level.attempts < 3, 4.0)
	_check(level.attempts == 2, "até queimar a bola")
	await _seconds(0.3)
	_check(lava.global_position.y == start, "a lava recua para a bola nova")


func test_mechanic_hot_rock() -> void:
	var level := await _open_mechanic("hot_rock", Vector2(100, 100))
	var hot: Mechanic = level.get_node("HotRock")
	await _shoot(level, Vector2(100, -80), Vector2(0, 400), 0.3)
	_check(hot._hits == 1 and not hot._broken, "a rocha racha no primeiro quique")
	await _shoot(level, Vector2(100, -80), Vector2(0, 400), 0.3)
	_check(hot._broken, "e quebra no segundo")


func test_mechanic_gravity() -> void:
	var level := await _open_mechanic("gravity", Vector2(0, 0))
	await _shoot(level, Vector2(0, -100), Vector2.ZERO, 0.4)
	_check(level.ball.linear_velocity.y < 200.0, "a bola cai devagar na zona")
	await _shoot(level, Vector2(600, -300), Vector2.ZERO, 0.4)
	_check(level.ball.gravity_scale == 1.0 and level.ball.linear_velocity.y > 300.0, "fora dela a gravidade volta")


func test_mechanic_gravity_switch() -> void:
	var level := await _open_mechanic("gravity_switch", Vector2(-600, -300))
	await _shoot(level, Vector2(0, 100), Vector2.ZERO, 0.1)
	await _click(Vector2(400, 300))
	await _seconds(0.6)
	_check(level.ball.linear_velocity.y < -300.0, "o toque faz a bola cair para cima")
	await _click(Vector2(400, 300))
	await _seconds(0.7)
	_check(level.ball.linear_velocity.y > 100.0, "e outro toque desfaz")
	await _click(Vector2(400, 300))
	await _until(func() -> bool: return level.attempts == 2, 3.0)
	_check(level.attempts == 2, "cair para fora pelo alto gasta a bola")
	await _seconds(0.8)
	_check(level.ball.gravity_scale == 1.0, "a bola nova cai para baixo")


func test_mechanic_planet() -> void:
	var level := await _open_mechanic("planet", Vector2(100, 0))
	await _shoot(level, Vector2(-150, -190), Vector2(900, 0), 0.35)
	_check(level.ball.linear_velocity.y > 350.0, "o planeta curva a trajetória: %s" % level.ball.linear_velocity)


func test_planet_contact_is_quiet() -> void:
	for speed: float in [0.0, 300.0, 700.0]:
		var level := await _open_mechanic("planet", Vector2(100, 0))
		await _shoot(level, Vector2(100, -200), Vector2(speed, 0), 0.0)
		var sounds := [0, 0]
		var last: int = Audio._next_effect
		for i in FPS * 4:
			await get_tree().physics_frame
			# Nos dois primeiros segundos a bola ainda pode escapar e pousar de novo.
			sounds[0 if i < FPS * 2 else 1] += posmod(Audio._next_effect - last, Audio.EFFECT_PLAYERS)
			last = Audio._next_effect
		_check(level.ball.position.distance_to(Vector2(100, 0)) < 200.0, "a bola fica presa no planeta")
		_check(sounds[0] >= 1, "a batida no planeta faz som")
		_check(sounds[1] == 0, "encostada no planeta, a bola não repete o som: %s a %d px/s" % [sounds, speed])


func test_mechanic_wormhole() -> void:
	var level := await _open_pair("wormhole", Vector2(0, 0), Vector2(500, -200))
	await _shoot(level, Vector2(-200, 0), Vector2(1000, 0), 0.25)
	_check(level.ball.linear_velocity.x < -900.0 and level.ball.position.x > 200.0, "o buraco de minhoca inverte a direção")


func test_mechanic_patrols() -> void:
	for id: String in Mechanics.ALL:
		if Mechanics.ALL[id].script != "patrol":
			continue
		var level := await _open_mechanic(id, Vector2(100, 0), {range = 200.0, vertical = false})
		var patrol: Mechanic = level.get_node(id.to_pascal_case())
		_check(patrol.is_in_group(Mechanic.MOVERS), "o gongo consegue parar %s" % id)
		var farthest := 0.0
		for i in 20:
			farthest = maxf(farthest, patrol._body.position.x)
			await _seconds(0.1)
		_check(farthest > 150.0, "%s faz a ronda" % id)
		await _shoot(level, patrol._body.global_position, Vector2.ZERO, 0.2)
		_check(level.attempts == 2, "%s mata a bola" % id)


func _open_mechanic(id: String, at: Vector2, options := {}) -> Level:
	var data := LevelData.create_empty()
	data.objects.append(LevelData.new_object(id, at).merged(options, true))
	return await _open_custom(data)


func _open_pair(id: String, first: Vector2, second: Vector2) -> Level:
	var data := LevelData.create_empty()
	data.objects.append(LevelData.new_object(id, first))
	data.objects.append(LevelData.new_object(id, second))
	return await _open_custom(data)


## Põe a bola em jogo em qualquer ponto, com a velocidade dada, e espera.
func _shoot(level: Level, from: Vector2, velocity: Vector2, wait: float) -> void:
	await _until(func() -> bool: return is_instance_valid(level.ball) and level.ball._spawned, 2.0)
	level.ball.release(velocity)
	level.ball.teleport(from, velocity)
	level.ball.kicked = true
	await _seconds(wait)


## O nome precisa ficar longe da borda verde, que se fecha para dentro no alto do cartão.
func _check_title(card: ShopCard) -> void:
	var title: Label = card.get_node("%Title")
	var center := title.position.x + title.size.x / 2.0
	var half := title.get_minimum_size().x / 2.0
	_check(center - half >= 35.0 and center + half <= 260.0, "o nome %s não encosta na borda do cartão" % title.text)


## Põe especiais no estoque do jogador.
func _stock(id: String, count: int) -> void:
	Progress._store("specials", id, count)


func _show_item(kind: StringName, id: String) -> void:
	_scene()._show_page(Progress.SHOP_ITEMS[kind].keys().find(id) / 10)
	await get_tree().process_frame


func _win_levels(first: int, last: int) -> void:
	for number in range(first, last + 1):
		await _win(number, false)


## Chuta com um chute vencedor conhecido e confere a vitória.
func _win(number: int, check_panel := true) -> void:
	var solution: Array = _solutions[number - 1]
	var level := await _open_level(number, solution[2])
	var actions: Array = solution[3] if solution.size() > 3 else []
	# As sem tempo vêm antes do chute.
	for action: Array in actions.filter(func(item: Array) -> bool: return item[0] == null):
		await _act(level, action)
	await _kick(level, solution[0], solution[1])
	for action: Array in actions.filter(func(item: Array) -> bool: return item[0] != null):
		await _act(level, action)
	await _until(func() -> bool: return level.finished or level.attempts < 3, 6.0)
	_check(level.finished and level.attempts == 3, "o chute faz o gol na fase %d" % number)
	if number < Progress.LEVEL_COUNT:
		_check(Progress.is_level_unlocked(number + 1), "desbloqueia a fase %d" % (number + 1))
	if check_panel:
		# O painel espera a comemoração e depois desce até o lugar.
		await _seconds(1.5)
		_check(level.get_node("Hud/WinPanel").visible, "mostra o painel de vitória")


## Espera os segundos da ação e a executa.
func _act(level: Level, action: Array) -> void:
	await _seconds(action[0] if action[0] else 0.0)
	match action[1]:
		"tap":
			await _click(_finger(action, 2))
		"hold":
			_mouse_button(_finger(action, 3), true)
			await _seconds(action[2])
			_mouse_button(_finger(action, 3), false)
		"draw":
			_draw_line(action.slice(2))
		"kick":
			await _kick(level, action[2], action[3])
		"drag":
			_drag(level.get_node(action[2])._body.global_position, Vector2(action[3], action[4]))


## Ponto da tela em que o dedo toca: o ponto da fase dado a partir de `index`, ou qualquer lugar.
func _finger(action: Array, index: int) -> Vector2:
	if action.size() <= index:
		return Vector2(400, 300)
	return get_viewport().get_canvas_transform() * Vector2(action[index], action[index + 1])


## Passa o dedo pelos pontos da fase, dados como x e y alternados.
func _draw_line(numbers: Array) -> void:
	var to_screen := get_viewport().get_canvas_transform()
	var last := Vector2(numbers[0], numbers[1])
	_mouse_button(to_screen * last, true)
	for i in range(2, numbers.size(), 2):
		last = Vector2(numbers[i], numbers[i + 1])
		_mouse_motion(to_screen * last)
	_mouse_button(to_screen * last, false)


## Arrasta de um ponto da fase até outro.
func _drag(from: Vector2, to: Vector2) -> void:
	var to_screen := get_viewport().get_canvas_transform()
	_mouse_button(to_screen * from, true)
	_mouse_motion(to_screen * to)
	_mouse_button(to_screen * to, false)


func _open(path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await _scene_change()


func _open_level(number: int, wait := 0.8) -> Level:
	await _open(Level.select(number))
	await _seconds(wait)
	return _scene() as Level


func _open_custom(data: LevelData) -> Level:
	EditorSession.open(data, "")
	await _open("res://scenes/editor/custom_level.tscn")
	await _seconds(0.8)
	return _scene() as Level


## Espera a troca de cena e o cálculo do layout, sem travar se ela não acontecer.
func _scene_change() -> void:
	var previous := _scene()
	await _until(func() -> bool: return _scene() != null and _scene() != previous, 2.0)
	await _seconds(0.05)


func _scene() -> Node:
	return get_tree().current_scene


## Puxa a bola para o lado oposto do chute e solta. 0 grau é para a direita, 90 é para cima.
func _kick(level: Level, degrees: float, power: float) -> void:
	var to_screen := get_viewport().get_canvas_transform()
	var pull := Vector2.from_angle(deg_to_rad(-degrees)) * Ball.FULL_POWER_DISTANCE * power
	_mouse_button(to_screen * level.ball.global_position, true)
	_mouse_button(to_screen * (level.ball.global_position - pull), false)


func _click_control(path: String) -> void:
	var control: Control = _scene().get_node(path)
	_check(control.is_visible_in_tree(), "%s está visível" % path)
	await _click(control.get_global_transform_with_canvas() * (control.size / 2.0))


func _click(screen_position: Vector2) -> void:
	_mouse_motion(screen_position)
	_mouse_button(screen_position, true)
	_mouse_button(screen_position, false)


## Converte um ponto da fase aberta no editor para a tela.
func _editor_point(point: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * point


func _mouse_motion(screen_position: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = screen_position
	event.global_position = screen_position
	get_viewport().push_input(event, true)


func _mouse_button(screen_position: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = screen_position
	event.global_position = screen_position
	get_viewport().push_input(event, true)


func _press_escape() -> void:
	_press_key(KEY_ESCAPE)


func _press_key(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	get_viewport().push_input(key, true)


func _seconds(duration: float) -> void:
	for i in roundi(duration * FPS):
		await get_tree().process_frame


func _until(condition: Callable, timeout: float) -> void:
	for i in roundi(timeout * FPS):
		if condition.call():
			return
		await get_tree().process_frame


func _reset_progress() -> void:
	DirAccess.remove_absolute(Progress.save_path)
	for path in LevelFiles.list():
		LevelFiles.remove(path)
	EditorSession.data = null
	Level.selected = 0
	Progress.reload()


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("  falhou: ", description)

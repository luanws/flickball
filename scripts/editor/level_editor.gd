extends Node2D
## Editor de fases: escolha uma ferramenta no painel e clique na fase.
## Botão direito apaga, botão do meio ou espaço arrasta a vista e a roda aproxima.

enum Drag { NONE, PAINT, MOVE, SELECT_AREA, PAN }

const SELECT := "select"
const ERASE := "erase"
const PAN := "pan"
const PLACE_BALL := "ball"
const PLACE_GOAL := "goal"
const TERRAIN_TOOLS := {"block": Terrain.BLOCK, "ramp_up": Terrain.RAMP_UP, "ramp_down": Terrain.RAMP_DOWN}
const TERRAIN_ICONS := {"block": Terrain.Tile.SURFACE, "ramp_up": Terrain.Tile.RAMP_UP, "ramp_down": Terrain.Tile.RAMP_DOWN}
## Ferramentas na ordem do painel: nome, ícone e tecla. O ícone do terreno vem do piso da fase.
const TOOLS := {
	SELECT: ["Seleção", "res://assets/ui/cursor.png", KEY_V],
	ERASE: ["Apagar", "res://assets/ui/eraser.png", KEY_E],
	PAN: ["Vista", "res://assets/ui/hand.png", KEY_H],
	"block": ["Terreno", "", KEY_1],
	"ramp_up": ["Subida", "", KEY_2],
	"ramp_down": ["Descida", "", KEY_3],
	PLACE_BALL: ["Bola", "res://assets/sprites/ball.png", KEY_B],
	PLACE_GOAL: ["Gol", "res://assets/sprites/goal.png", KEY_G],
	"crate": ["Caixa", "res://assets/sprites/crate.png", KEY_C],
	"tnt": ["TNT", "res://assets/sprites/tnt.png", KEY_T],
	"saw": ["Serra", "res://assets/sprites/saw.png", KEY_S],
	"skewer": ["Espeto", "res://assets/sprites/skewer.png", KEY_P],
	"small_skewer": ["Espetinho", "res://assets/sprites/small_skewer.png", KEY_O],
	"coin_bronze": ["Bronze", "res://assets/sprites/coin_bronze.png", KEY_4],
	"coin_silver": ["Prata", "res://assets/sprites/coin_silver.png", KEY_5],
	"coin_gold": ["Ouro", "res://assets/sprites/coin_gold.png", KEY_6],
}

const SNAP := 50.0
const HISTORY_LIMIT := 100
const STATUS_TIME := 4.0
const MIN_ZOOM := 0.25
const MAX_ZOOM := 2.0
const ZOOM_STEP := 1.15
const MENU_SCENE := "res://scenes/ui/menu.tscn"
const TEST_SCENE := "res://scenes/editor/custom_level.tscn"

## Compartilhada entre edições para copiar de uma fase e colar em outra.
static var _clipboard: Array[Dictionary] = []

var data: LevelData
var tool := SELECT

var _drag := Drag.NONE
var _drag_start := Vector2.ZERO
var _drag_origins := {}
var _erasing := false
var _space_held := false
var _updating_fields := false
var _status_serial := 0
var _tool_buttons := {}
var _tool_group := ButtonGroup.new()
## Mundos que têm mecânicas, na ordem das fases.
var _worlds: Array[String] = []
var _shown_background := ""
var _confirmed_action := Callable()
var _listed_paths: PackedStringArray = []

@onready var _canvas: EditorCanvas = $Canvas
@onready var _camera: Camera2D = $Camera
@onready var _panel: Control = %Panel
@onready var _tool_grid: Container = %ToolGrid
@onready var _name: LineEdit = %NameEdit
@onready var _background: OptionButton = %BackgroundOption
@onready var _ground: OptionButton = %GroundOption
@onready var _columns: SpinBox = %ColumnsSpin
@onready var _attempts: SpinBox = %AttemptsSpin
@onready var _object_card: Control = %ObjectCard
@onready var _world: OptionButton = %WorldOption
@onready var _mechanic_grid: Container = %MechanicGrid
@onready var _range: SpinBox = %RangeSpin
@onready var _speed: SpinBox = %SpeedSpin
@onready var _vertical: CheckBox = %VerticalCheck
@onready var _angle: SpinBox = %AngleSpin
@onready var _link: SpinBox = %LinkSpin
## O que mostrar no cartão do objeto para cada opção dele.
@onready var _option_rows := {
	"range": %RangeRow, "speed": %SpeedRow, "vertical": _vertical, "angle": %AngleRow, "link": %LinkRow,
}
@onready var _status: Label = %Status
@onready var _undo_button: Button = %UndoButton
@onready var _redo_button: Button = %RedoButton
@onready var _confirm: ConfirmationDialog = %ConfirmDialog
@onready var _open_dialog: ConfirmationDialog = %OpenDialog
@onready var _level_list: ItemList = %LevelList


#region Preparação

func _ready() -> void:
	Audio.play_menu_music()
	RenderingServer.set_default_clear_color(Color(0.13, 0.16, 0.2))
	_build_tools()
	_setup_fields()
	_connect_buttons()
	_confirm.confirmed.connect(func() -> void: _confirmed_action.call())
	_confirm.cancel_button_text = "Cancelar"
	_open_dialog.cancel_button_text = "Fechar"
	_open_dialog.add_button("Apagar", false, "delete")
	_open_dialog.custom_action.connect(_on_open_dialog_action)
	_open_dialog.confirmed.connect(_open_selected)
	_level_list.item_activated.connect(func(_index: int) -> void:
		_open_dialog.hide()
		_open_selected())
	get_viewport().size_changed.connect(_fit_view)
	if EditorSession.data == null:
		EditorSession.open(LevelData.create_empty(), "")
	_load_data(EditorSession.data)
	_select_tool(SELECT)
	_fit_view()


func _build_tools() -> void:
	for id: String in TOOLS:
		var info: Array = TOOLS[id]
		var icon: Texture2D = load(info[1]) if info[1] else null
		_add_tool_button(_tool_grid, id, info[0], icon, "%s (%s)" % [info[0], OS.get_keycode_string(info[2])])
	for id: String in Mechanics.ALL:
		if Mechanics.ALL[id].world not in _worlds:
			_worlds.append(Mechanics.ALL[id].world)
			_world.add_item(LevelData.BACKGROUNDS[_worlds[-1]])
	_world.item_selected.connect(_show_mechanics)
	_show_mechanics(0)


func _add_tool_button(grid: Container, id: String, text: String, icon: Texture2D, tooltip: String) -> void:
	var button := Button.new()
	button.name = id
	button.text = text
	button.icon = icon
	button.tooltip_text = tooltip
	button.toggle_mode = true
	button.button_group = _tool_group
	button.focus_mode = Control.FOCUS_NONE
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.custom_minimum_size = Vector2(0.0, 94.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.add_theme_font_size_override(&"font_size", 20)
	button.pressed.connect(_select_tool.bind(id))
	grid.add_child(button)
	_tool_buttons[id] = button


## Troca as mecânicas do painel pelas do mundo escolhido.
func _show_mechanics(world: int) -> void:
	for button in _mechanic_grid.get_children():
		_tool_buttons.erase(String(button.name))
		_mechanic_grid.remove_child(button)
		button.queue_free()
	for id: String in Mechanics.of_world(_worlds[world]):
		var title: String = Mechanics.ALL[id].name
		_add_tool_button(_mechanic_grid, id, title, Mechanics.icon(id), title)
	if tool in Mechanics.ALL and tool not in _tool_buttons:
		_select_tool(SELECT)


func _setup_fields() -> void:
	for id: String in LevelData.BACKGROUNDS:
		_background.add_item(LevelData.BACKGROUNDS[id])
	_ground.add_item("Do cenário")
	for id: String in Terrain.GROUNDS:
		_ground.add_item(Terrain.GROUNDS[id])
	_name.max_length = LevelData.MAX_NAME_LENGTH
	_columns.min_value = LevelData.MIN_COLUMNS
	_columns.max_value = LevelData.MAX_COLUMNS
	_attempts.max_value = LevelData.MAX_ATTEMPTS
	_range.max_value = LevelData.MAX_RANGE
	_speed.min_value = LevelData.MIN_SPEED
	_speed.max_value = LevelData.MAX_SPEED
	_name.text_changed.connect(func(text: String) -> void: _edit_field(func() -> void: data.name = text))
	_background.item_selected.connect(func(index: int) -> void:
		_edit_field(func() -> void: data.background = LevelData.BACKGROUNDS.keys()[index]))
	# O primeiro item deixa o piso por conta do cenário.
	_ground.item_selected.connect(func(index: int) -> void:
		_edit_field(func() -> void: data.ground = Terrain.GROUNDS.keys()[index - 1] if index else ""))
	_columns.value_changed.connect(func(value: float) -> void:
		_edit_field(func() -> void:
			_canvas.selection = []
			data.resize(int(value))))
	_attempts.value_changed.connect(func(value: float) -> void:
		_edit_field(func() -> void: data.attempts = int(value)))
	_range.value_changed.connect(func(value: float) -> void: _edit_option("range", value))
	_speed.value_changed.connect(func(value: float) -> void: _edit_option("speed", value))
	_vertical.toggled.connect(func(value: bool) -> void: _edit_option("vertical", value))
	_angle.value_changed.connect(func(value: float) -> void: _edit_option("angle", value))
	_link.value_changed.connect(func(value: float) -> void: _edit_option("link", int(value)))


func _connect_buttons() -> void:
	%NewButton.pressed.connect(_guard_unsaved.bind("Criar outra fase", _new_level))
	%OpenButton.pressed.connect(_guard_unsaved.bind("Abrir outra fase", _show_open_dialog))
	%SaveButton.pressed.connect(_save)
	%TestButton.pressed.connect(_test)
	%BackButton.pressed.connect(_leave)
	_undo_button.pressed.connect(_undo)
	_redo_button.pressed.connect(_redo)
	%ZoomInButton.pressed.connect(func() -> void: _zoom_at(_view_center(), ZOOM_STEP))
	%ZoomOutButton.pressed.connect(func() -> void: _zoom_at(_view_center(), 1.0 / ZOOM_STEP))
	%FitButton.pressed.connect(_fit_view)

#endregion


#region Dados e histórico

func _load_data(level: LevelData) -> void:
	data = level
	EditorSession.data = level
	_canvas.data = level
	_canvas.selection = []
	_refresh()


## Redesenha a fase e os campos do painel sem criar um passo no histórico.
func _refresh() -> void:
	_canvas.refresh()
	_updating_fields = true
	if _name.text != data.name:
		_name.text = data.name
	_background.select(LevelData.BACKGROUNDS.keys().find(data.background))
	_ground.select(Terrain.GROUNDS.keys().find(data.ground) + 1)
	for id: String in TERRAIN_ICONS:
		_tool_buttons[id].icon = Terrain.icon(data.ground_id(), TERRAIN_ICONS[id])
	_tool_buttons["crate"].icon = data.crate_texture()
	_columns.value = data.columns
	_attempts.value = data.attempts
	if _shown_background != data.background:
		_shown_background = data.background
		if data.background in _worlds:
			_world.select(_worlds.find(data.background))
			_show_mechanics(_world.selected)
	_object_card.visible = false
	for key in LevelData.OPTIONS:
		var objects := _objects_with(key)
		_option_rows[key].visible = not objects.is_empty()
		if objects.is_empty():
			continue
		_object_card.visible = true
		if key == "vertical":
			_vertical.button_pressed = objects[0].vertical
		else:
			var field: SpinBox = {"range": _range, "speed": _speed, "angle": _angle, "link": _link}[key]
			field.value = objects[0][key]
	_updating_fields = false
	_undo_button.disabled = EditorSession.undo_history.size() < 2
	_redo_button.disabled = EditorSession.redo_history.is_empty()


## Registra o estado atual no histórico, se ele mudou.
func _commit() -> void:
	var json := data.to_json()
	var history := EditorSession.undo_history
	if history.is_empty() or history[-1] != json:
		history.append(json)
		if history.size() > HISTORY_LIMIT:
			history.pop_front()
		EditorSession.redo_history.clear()
	_refresh()


func _undo() -> void:
	if EditorSession.undo_history.size() > 1:
		EditorSession.redo_history.append(EditorSession.undo_history.pop_back())
		_load_data(LevelData.from_json(EditorSession.undo_history[-1]))


func _redo() -> void:
	if EditorSession.redo_history:
		EditorSession.undo_history.append(EditorSession.redo_history.pop_back())
		_load_data(LevelData.from_json(EditorSession.undo_history[-1]))


func _edit_field(edit: Callable) -> void:
	if not _updating_fields:
		edit.call()
		_commit()


func _edit_option(key: String, value: Variant) -> void:
	_edit_field(func() -> void:
		for object in _objects_with(key):
			object[key] = value)


## Objetos selecionados que têm a opção.
func _objects_with(key: String) -> Array:
	return _canvas.selection.filter(func(id: int) -> bool: return id >= 0 and key in data.objects[id]) \
			.map(func(id: int) -> Dictionary: return data.objects[id])

#endregion


#region Arquivos

func _new_level() -> void:
	EditorSession.open(LevelData.create_empty(), "")
	_load_data(EditorSession.data)
	_fit_view()


func _save() -> void:
	# As fases do jogo têm arquivo fixo, qualquer que seja o nome.
	var path := EditorSession.path if EditorSession.path.begins_with("res://") else LevelFiles.path_for(data.name)
	# Só pergunta quando o arquivo é de outra fase.
	if path != EditorSession.path and FileAccess.file_exists(path):
		_ask("Já existe uma fase chamada \"%s\". Substituir?" % data.name, "Substituir", _save_to.bind(path))
	else:
		_save_to(path)


func _save_to(path: String) -> void:
	var error := LevelFiles.save(data, path)
	if error != OK:
		_show_status("Não foi possível salvar: %s" % error_string(error))
		return
	EditorSession.path = path
	EditorSession.saved_json = data.to_json()
	_show_status("Fase salva.")


func _show_open_dialog() -> void:
	_listed_paths = LevelFiles.list()
	_level_list.clear()
	for path in _listed_paths:
		var level := LevelFiles.read(path)
		_level_list.add_item(level.name if level else "%s (inválida)" % path.get_file())
	if _listed_paths.is_empty():
		_show_status("Você ainda não salvou nenhuma fase.")
		return
	_level_list.select(0)
	_open_dialog.popup_centered()


func _open_selected() -> void:
	var selected := _level_list.get_selected_items()
	if selected.is_empty():
		return
	var path := _listed_paths[selected[0]]
	var level := LevelFiles.read(path)
	if level == null:
		_show_status("Este arquivo não é uma fase válida.")
		return
	EditorSession.open(level, path)
	_load_data(level)
	_fit_view()


func _on_open_dialog_action(action: StringName) -> void:
	var selected := _level_list.get_selected_items()
	if action != &"delete" or selected.is_empty():
		return
	var path := _listed_paths[selected[0]]
	_open_dialog.hide()
	_ask("Apagar \"%s\"? Não dá para desfazer." % _level_list.get_item_text(selected[0]), "Apagar", func() -> void:
		LevelFiles.remove(path)
		if path == EditorSession.path:
			EditorSession.path = ""
			EditorSession.saved_json = ""
		_show_status("Fase apagada."))


func _test() -> void:
	var problem := data.problem()
	if problem:
		_show_status(problem)
		return
	get_tree().change_scene_to_file(TEST_SCENE)


func _leave() -> void:
	_guard_unsaved("Sair do editor", func() -> void:
		EditorSession.data = null
		get_tree().change_scene_to_file(MENU_SCENE))


## Executa a ação direto ou, se há mudanças não salvas, só depois de confirmar.
func _guard_unsaved(action_name: String, action: Callable) -> void:
	if EditorSession.has_unsaved_changes():
		_ask("%s descarta as mudanças não salvas. Continuar?" % action_name, "Descartar", action)
	else:
		action.call()


func _ask(question: String, confirm_text: String, action: Callable) -> void:
	_confirmed_action = action
	_confirm.dialog_text = question
	_confirm.ok_button_text = confirm_text
	_confirm.popup_centered()


func _show_status(text: String) -> void:
	_status.text = text
	_status_serial += 1
	var serial := _status_serial
	await get_tree().create_timer(STATUS_TIME).timeout
	if serial == _status_serial:
		_status.text = ""

#endregion


#region Entrada

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventMouseMotion:
		_on_mouse_motion(event)
	elif event is InputEventKey:
		_on_key(event)


func _on_mouse_button(event: InputEventMouseButton) -> void:
	var point := _to_world(event.position)
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				_zoom_at(event.position, ZOOM_STEP)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				_zoom_at(event.position, 1.0 / ZOOM_STEP)
		MOUSE_BUTTON_MIDDLE:
			_drag = Drag.PAN if event.pressed else Drag.NONE
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
			if event.pressed:
				get_viewport().gui_release_focus()
				_erasing = event.button_index == MOUSE_BUTTON_RIGHT or tool == ERASE
				_press(point)
			else:
				_release(point)


func _on_mouse_motion(event: InputEventMouseMotion) -> void:
	var point := _to_world(event.position)
	match _drag:
		Drag.PAN:
			_camera.position -= event.relative / _camera.zoom
		Drag.PAINT:
			_paint(point)
		Drag.MOVE:
			_move_selection(point - _drag_start)
		Drag.SELECT_AREA:
			_canvas.highlight = Rect2(_drag_start, point - _drag_start).abs()
		Drag.NONE:
			_update_hover(point)


func _on_key(event: InputEventKey) -> void:
	if event.keycode == KEY_SPACE:
		_space_held = event.pressed
	if not event.pressed:
		return
	if event.ctrl_pressed:
		match event.keycode:
			KEY_Z when event.shift_pressed:
				_redo()
			KEY_Z:
				_undo()
			KEY_Y:
				_redo()
			KEY_S:
				_save()
			KEY_C:
				_copy()
			KEY_X:
				_copy()
				_delete_selection()
			KEY_V:
				_paste(_to_world(get_viewport().get_mouse_position()))
		return
	if event.echo:
		return
	match event.keycode:
		KEY_F5:
			_test()
		KEY_DELETE, KEY_BACKSPACE:
			_delete_selection()
		_:
			for id: String in TOOLS:
				if TOOLS[id][2] == event.keycode:
					_select_tool(id)


## Esc limpa a seleção e, sem seleção, sai do editor.
func _on_back_requested() -> void:
	if _canvas.selection:
		_canvas.selection = []
		_refresh()
	else:
		_leave()


func _press(point: Vector2) -> void:
	_drag_start = point
	if _space_held or (tool == PAN and not _erasing):
		_drag = Drag.PAN
	elif _erasing:
		_drag = Drag.PAINT
		_paint(point)
	elif tool == SELECT:
		_press_select(point)
	elif tool in TERRAIN_TOOLS:
		_drag = Drag.PAINT
		_paint(point)
	elif data.bounds().has_point(point):
		_place(point)


func _press_select(point: Vector2) -> void:
	var item: Variant = _canvas.item_at(point)
	if item == null:
		_canvas.selection = []
		_drag = Drag.SELECT_AREA
	else:
		if item not in _canvas.selection:
			_canvas.selection = [item] as Array[int]
		_drag_origins = {}
		for id in _canvas.selection:
			_drag_origins[id] = _canvas.position_of(id)
		_drag = Drag.MOVE
	_refresh()


func _release(point: Vector2) -> void:
	if _drag == Drag.SELECT_AREA:
		_canvas.selection = _canvas.items_in(Rect2(_drag_start, point - _drag_start).abs().grow(1.0))
		_canvas.highlight = Rect2()
	_drag = Drag.NONE
	_commit()

#endregion


#region Edição

func _select_tool(id: String) -> void:
	tool = id
	_tool_buttons[id].button_pressed = true
	_canvas.highlight = Rect2()
	if id != SELECT and _canvas.selection:
		_canvas.selection = []
		_refresh()


## Pinta ou apaga o que está sob o ponteiro.
func _paint(point: Vector2) -> void:
	var cell := LevelData.cell_at(point)
	if not _erasing:
		data.set_terrain(cell, TERRAIN_TOOLS[tool])
	else:
		var item: Variant = _canvas.item_at(point)
		if item is int and item >= 0:
			_canvas.selection = []
			data.objects.remove_at(item)
		else:
			data.set_terrain(cell, "")
	_canvas.refresh()


func _place(point: Vector2) -> void:
	var target := _placement(tool, point)
	if tool == PLACE_BALL:
		data.ball = target
	elif tool == PLACE_GOAL:
		data.goal = target
	elif data.objects.size() >= LevelData.MAX_OBJECTS:
		_show_status("A fase chegou ao limite de %d objetos." % LevelData.MAX_OBJECTS)
		return
	else:
		var object := LevelData.new_object(tool, target)
		if object in data.objects:
			return
		data.objects.append(object)
	_canvas.refresh()


## Encaixa o ponto na grade. O que fica no chão encaixa pela base.
func _placement(type: String, point: Vector2) -> Vector2:
	var target := point.snappedf(SNAP)
	var size := _size_of(type)
	if type in [PLACE_BALL, PLACE_GOAL] or LevelData.OBJECTS[type].get("grounded", false):
		target.y = snappedf(point.y + size.y / 2.0, SNAP) - size.y / 2.0
	return data.clamp_point(target)


func _size_of(type: String) -> Vector2:
	match type:
		PLACE_BALL:
			return EditorCanvas.BALL_SIZE
		PLACE_GOAL:
			return EditorCanvas.GOAL_SIZE
	return LevelData.OBJECTS[type].size


func _move_selection(offset: Vector2) -> void:
	offset = offset.snappedf(SNAP)
	for id: int in _drag_origins:
		var target := data.clamp_point(_drag_origins[id] + offset)
		if id == EditorCanvas.BALL:
			data.ball = target
		elif id == EditorCanvas.GOAL:
			data.goal = target
		else:
			data.objects[id].x = target.x
			data.objects[id].y = target.y
	_canvas.refresh()


## A bola e o gol são obrigatórios e continuam na fase.
func _delete_selection() -> void:
	var ids := _canvas.selection.filter(func(id: int) -> bool: return id >= 0)
	ids.sort()
	ids.reverse()
	_canvas.selection = []
	for id: int in ids:
		data.objects.remove_at(id)
	_commit()


func _copy() -> void:
	var ids := _canvas.selection.filter(func(id: int) -> bool: return id >= 0)
	# Na ordem da fase, para a cópia manter quem fica por cima.
	ids.sort()
	_clipboard.assign(ids.map(func(id: int) -> Dictionary: return data.objects[id].duplicate()))


## Cola os objetos copiados com o centro deles no ponteiro.
func _paste(point: Vector2) -> void:
	if _clipboard.is_empty() or data.objects.size() + _clipboard.size() > LevelData.MAX_OBJECTS:
		return
	var center := Vector2.ZERO
	for object in _clipboard:
		center += Vector2(object.x, object.y) / _clipboard.size()
	var offset := (point - center).snappedf(SNAP)
	var pasted: Array[int] = []
	for object in _clipboard:
		var copy := object.duplicate()
		var target := data.clamp_point(Vector2(copy.x, copy.y) + offset)
		copy.x = target.x
		copy.y = target.y
		pasted.append(data.objects.size())
		data.objects.append(copy)
	_select_tool(SELECT)
	_canvas.selection = pasted
	_commit()


func _update_hover(point: Vector2) -> void:
	if tool in [SELECT, PAN] or not data.bounds().has_point(point):
		_canvas.highlight = Rect2()
	elif tool in TERRAIN_TOOLS or tool == ERASE:
		_canvas.highlight = Rect2(LevelData.cell_at(point) * LevelData.CELL, Vector2.ONE * LevelData.CELL)
	else:
		var size := _size_of(tool)
		_canvas.highlight = Rect2(_placement(tool, point) - size / 2.0, size)

#endregion


#region Vista

func _to_world(screen_position: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_position


## Centro da parte da tela que o painel não cobre.
func _view_center() -> Vector2:
	var screen := get_viewport_rect().size
	return Vector2((_panel.size.x + screen.x) / 2.0, screen.y / 2.0)


## Mostra a altura toda da fase e, se couber, a largura também.
func _fit_view() -> void:
	var screen := get_viewport_rect().size
	var area := data.bounds().grow(40.0)
	var free := Vector2(screen.x - _panel.size.x, screen.y)
	_camera.zoom = Vector2.ONE * clampf(minf(free.x / minf(area.size.x, 2200.0), free.y / area.size.y), MIN_ZOOM, MAX_ZOOM)
	var visible_width := minf(area.size.x, free.x / _camera.zoom.x)
	var center := Vector2(area.position.x + visible_width / 2.0, area.get_center().y)
	_camera.position = center - (_view_center() - screen / 2.0) / _camera.zoom


## Aproxima mantendo parado o ponto da tela informado.
func _zoom_at(screen_point: Vector2, factor: float) -> void:
	var from_center := screen_point - get_viewport_rect().size / 2.0
	var before := _camera.position + from_center / _camera.zoom
	_camera.zoom = Vector2.ONE * clampf(_camera.zoom.x * factor, MIN_ZOOM, MAX_ZOOM)
	_camera.position = before - from_center / _camera.zoom

#endregion

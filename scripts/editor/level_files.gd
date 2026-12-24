class_name LevelFiles
## Fases criadas pelo jogador, um arquivo JSON para cada uma.

static var folder := "user://levels"


## Caminhos das fases salvas, em ordem alfabética.
static func list() -> PackedStringArray:
	var paths: PackedStringArray = []
	for file in DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray():
		if file.get_extension() == "json":
			paths.append(folder.path_join(file))
	return paths


static func path_for(level_name: String) -> String:
	var file := level_name.strip_edges().to_lower().replace(".", "").validate_filename()
	return folder.path_join("%s.json" % (file if file else "fase"))


static func save(data: LevelData, path: String) -> Error:
	DirAccess.make_dir_recursive_absolute(folder)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(data.to_text())
	return file.get_error()


## Devolve null se o arquivo não existir ou não for uma fase válida.
static func read(path: String) -> LevelData:
	return LevelData.from_json(FileAccess.get_file_as_string(path))


static func remove(path: String) -> Error:
	return DirAccess.remove_absolute(path)

class_name EditorSession
## Estado do editor que sobrevive ao teste da fase, que troca de cena.

static var data: LevelData
## Arquivo da fase aberta. Vazio enquanto ela nunca foi salva.
static var path := ""
static var saved_json := ""
## JSON da fase a cada passo. O último é o estado atual.
static var undo_history: Array[String] = []
static var redo_history: Array[String] = []


static func open(level: LevelData, file_path: String) -> void:
	data = level
	path = file_path
	saved_json = level.to_json()
	undo_history = [saved_json]
	redo_history = []


static func has_unsaved_changes() -> bool:
	return data != null and data.to_json() != saved_json

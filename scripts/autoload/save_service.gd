extends Node
## Autoload "SaveService".
##
## Guarda el progreso (récord y estrellas por nivel) en un JSON en user://.
## Todo el juego pasa por acá para leer/escribir el save: el día que sumemos
## nube (EOS Player Data Storage o Steam Cloud), se cambia solo este archivo.

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

var _data := {"version": SAVE_VERSION, "levels": {}}


func _ready() -> void:
	_load()


func best_score(level_id: String) -> int:
	return int(_level_entry(level_id).get("best_score", 0))


func best_stars(level_id: String) -> int:
	return int(_level_entry(level_id).get("stars", 0))


## Registra el resultado de una partida. Devuelve true si es récord nuevo.
func record_result(level_id: String, score: int, stars: int) -> bool:
	var levels: Dictionary = _data["levels"]
	var entry := _level_entry(level_id)
	var is_new_best := score > int(entry.get("best_score", 0))
	if is_new_best:
		entry["best_score"] = score
	entry["stars"] = maxi(int(entry.get("stars", 0)), stars)
	entry["plays"] = int(entry.get("plays", 0)) + 1
	levels[level_id] = entry
	_save()
	return is_new_best


func _level_entry(level_id: String) -> Dictionary:
	var levels: Dictionary = _data["levels"]
	var entry: Dictionary = levels.get(level_id, {})
	return entry


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("No se pudo abrir el save: %s" % error_string(FileAccess.get_open_error()))
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and (parsed as Dictionary).get("levels") is Dictionary:
		_data = parsed
	else:
		push_warning("Save corrupto o desconocido, se ignora.")


func _save() -> void:
	_data["version"] = SAVE_VERSION
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("No se pudo guardar: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(_data, "\t"))

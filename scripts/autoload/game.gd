extends Node
## Autoload "Game".
##
## Catálogo de niveles y navegación entre escenas (menú <-> nivel).
## Para sumar un nivel: crear su .tres en data/levels/ y agregarlo a LEVEL_PATHS.

const MENU_SCENE := "res://scenes/main.tscn"
const LEVEL_SCENE := "res://scenes/level.tscn"

const LEVEL_PATHS: Array[String] = [
	"res://data/levels/level_1_1.tres",
	"res://data/levels/level_1_2.tres",
]

var current_level_index := 0


func level_count() -> int:
	return LEVEL_PATHS.size()


func load_level(index: int) -> LevelData:
	return load(LEVEL_PATHS[index]) as LevelData


func current_level() -> LevelData:
	return load_level(clampi(current_level_index, 0, LEVEL_PATHS.size() - 1))


func has_next_level() -> bool:
	return current_level_index + 1 < LEVEL_PATHS.size()


func play_level(index: int) -> void:
	current_level_index = index
	get_tree().paused = false
	get_tree().change_scene_to_file(LEVEL_SCENE)


func play_next_level() -> void:
	if has_next_level():
		play_level(current_level_index + 1)


func restart_level() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func go_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)


func quit_game() -> void:
	get_tree().quit()

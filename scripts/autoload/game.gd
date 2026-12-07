extends Node
## Autoload "Game".
##
## Catálogo de niveles agrupados en secciones, reglas de desbloqueo y navegación
## entre escenas: Menú principal -> Lobby -> Selección de nivel -> Nivel.
##
## Desbloqueo:
##   - Un nivel se habilita con al menos 1 estrella en el nivel inmediatamente anterior.
##   - El primer nivel de una sección, además, pide la mitad de las estrellas posibles
##     de la sección anterior (redondeando para arriba si el total es impar).
##
## Para sumar un nivel: crear su .tres en data/levels/ y agregarlo en SECTIONS.

const MENU_SCENE := "res://scenes/main.tscn"
const LOBBY_SCENE := "res://scenes/lobby.tscn"
const LEVEL_SELECT_SCENE := "res://scenes/level_select.tscn"
const LEVEL_SCENE := "res://scenes/level.tscn"

const STARS_PER_LEVEL := 4
## Para probar: true habilita todos los niveles sin importar las estrellas.
const UNLOCK_ALL := false

## Nombre de cada sección en castellano (se traduce al mostrarse).
const SECTIONS := [
	{
		"name": "La cocina del barrio",
		"levels": [
			"res://data/levels/level_1_1.tres",
			"res://data/levels/level_1_2.tres",
		],
	},
	{
		"name": "Hora pico",
		"levels": [
			"res://data/levels/level_2_1.tres",
		],
	},
]

var current_level_index := 0

var _paths: Array[String] = []        # índice global -> ruta
var _section_of: Array[int] = []      # índice global -> sección
var _section_start: Array[int] = []   # sección -> índice global de su primer nivel
var _cache := {}                      # ruta -> LevelData


func _ready() -> void:
	for s in SECTIONS.size():
		_section_start.append(_paths.size())
		for path: String in SECTIONS[s]["levels"]:
			_paths.append(path)
			_section_of.append(s)


# --- Catálogo --------------------------------------------------------------------

func level_count() -> int:
	return _paths.size()


func section_count() -> int:
	return SECTIONS.size()


func section_name(section: int) -> String:
	return SECTIONS[section]["name"]


func section_of(index: int) -> int:
	return _section_of[index]


## Índices globales de los niveles de una sección.
func section_levels(section: int) -> Array[int]:
	var result: Array[int] = []
	for i in _paths.size():
		if _section_of[i] == section:
			result.append(i)
	return result


func load_level(index: int) -> LevelData:
	var path := _paths[index]
	if not _cache.has(path):
		_cache[path] = load(path) as LevelData
	return _cache[path]


func current_level() -> LevelData:
	return load_level(clampi(current_level_index, 0, _paths.size() - 1))


# --- Estrellas y desbloqueo ------------------------------------------------------

func level_stars(index: int) -> int:
	return SaveService.best_stars(load_level(index).level_id)


func section_stars(section: int) -> int:
	var total := 0
	for i in section_levels(section):
		total += level_stars(i)
	return total


func section_max_stars(section: int) -> int:
	return section_levels(section).size() * STARS_PER_LEVEL


## Estrellas que pide una sección para habilitarse (0 para la primera).
func stars_needed_for_section(section: int) -> int:
	if section <= 0:
		return 0
	return ceili(section_max_stars(section - 1) / 2.0)


func is_unlocked(index: int) -> bool:
	return UNLOCK_ALL or unlock_reason(index).is_empty()


## Por qué está bloqueado un nivel, ya traducido ("" si está habilitado).
func unlock_reason(index: int) -> String:
	if index <= 0:
		return ""
	var reasons: PackedStringArray = []
	var section := section_of(index)
	if index == _section_start[section]:
		var needed := stars_needed_for_section(section)
		if section_stars(section - 1) < needed:
			reasons.append(I18n.t("Necesitás %d★ en «%s»") % [needed, I18n.t(section_name(section - 1))])
	if level_stars(index - 1) < 1:
		reasons.append(I18n.t("Conseguí 1★ en %s") % load_level(index - 1).level_id)
	return "\n".join(reasons)


func unlocked_count() -> int:
	var count := 0
	for i in _paths.size():
		if is_unlocked(i):
			count += 1
	return count


func has_next_level() -> bool:
	return current_level_index + 1 < _paths.size() and is_unlocked(current_level_index + 1)


# --- Navegación ------------------------------------------------------------------

func play_level(index: int) -> void:
	if not is_unlocked(index):
		return
	current_level_index = index
	_change_scene(LEVEL_SCENE)


func play_next_level() -> void:
	if has_next_level():
		play_level(current_level_index + 1)


func restart_level() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func go_to_menu() -> void:
	_change_scene(MENU_SCENE)


func go_to_lobby() -> void:
	_change_scene(LOBBY_SCENE)


func go_to_level_select() -> void:
	_change_scene(LEVEL_SELECT_SCENE)


func quit_game() -> void:
	get_tree().quit()


func _change_scene(path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(path)

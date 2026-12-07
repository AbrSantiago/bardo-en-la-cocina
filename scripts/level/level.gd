class_name Level
extends Node3D
## Arma un nivel a partir de un LevelData (layout en texto), spawnea a los chefs
## de cada slot y maneja el ciclo de la partida:
##   ESPERANDO -> CUENTA REGRESIVA -> JUGANDO -> TERMINADO (estrellas + récord)
##
## Si la escena no trae un LevelData asignado, usa el nivel elegido en el menú
## (Game.current_level()).

enum State { WAITING, COUNTDOWN, PLAYING, FINISHED }

const CELL := 1.0
const COUNTDOWN_TIME := 3.0

const CRATE_IDS := {"T": "tomate", "L": "lechuga", "O": "cebolla", "M": "carne", "B": "pan"}

@export var level_data: LevelData

var state := State.WAITING
var time_left := 0.0
var countdown := 0.0
var order_manager: OrderManager
var result := {}   ## Se llena al terminar: score, stars, best, new_best, delivered, failed.

var _spawn_points: Array[Vector3] = []
var _chefs := {}   # slot -> Chef
var _items_root: Node3D
var _pause_menu: PauseMenu


func _ready() -> void:
	if level_data == null:
		level_data = Game.current_level()
	_items_root = Node3D.new()
	_items_root.name = "Items"
	add_child(_items_root)

	_build_environment()
	var grid_size := _build_layout()
	_build_camera(grid_size)

	order_manager = OrderManager.new()
	order_manager.name = "OrderManager"
	order_manager.data = level_data
	add_child(order_manager)

	var hud := Hud.new()
	hud.level = self
	add_child(hud)

	_pause_menu = PauseMenu.new()
	_pause_menu.level = self
	add_child(_pause_menu)

	time_left = level_data.duration_sec
	for slot in PlayerSlots.player_count():
		_spawn_chef(slot)
	PlayerSlots.player_joined.connect(_spawn_chef)


func _physics_process(delta: float) -> void:
	match state:
		State.COUNTDOWN:
			countdown -= delta
			if countdown <= 0.0:
				state = State.PLAYING
				order_manager.start()
		State.PLAYING:
			time_left = maxf(time_left - delta, 0.0)
			if time_left <= 0.0:
				_finish()


func player_count() -> int:
	return _chefs.size()


# --- Partida ---------------------------------------------------------------------

func _spawn_chef(slot: int) -> void:
	if _chefs.has(slot):
		return
	var chef := Chef.new()
	chef.name = "Chef%d" % (slot + 1)
	chef.slot = slot
	chef.color = PlayerSlots.color_for(slot)
	chef.style = PlayerSlots.style_for(slot)
	chef.items_root = _items_root
	if not _spawn_points.is_empty():
		chef.spawn_point = _spawn_points[slot % _spawn_points.size()]
	chef.position = chef.spawn_point
	add_child(chef)
	_chefs[slot] = chef
	if state == State.WAITING:
		state = State.COUNTDOWN
		countdown = COUNTDOWN_TIME


func _finish() -> void:
	state = State.FINISHED
	order_manager.stop()
	for chef: Chef in _chefs.values():
		chef.frozen = true
	var score := order_manager.score
	var stars := level_data.stars_for(score)
	var previous_best := SaveService.best_score(level_data.level_id)
	var unlocked_before: int = Game.unlocked_count()
	var new_best: bool = SaveService.record_result(level_data.level_id, score, stars)
	var newly_unlocked: int = Game.unlocked_count() - unlocked_before
	result = {
		"score": score,
		"stars": stars,
		"best": maxi(previous_best, score),
		"new_best": new_best,
		"delivered": order_manager.delivered_count,
		"failed": order_manager.failed_count,
		"best_combo": order_manager.best_combo,
		"unlocked": newly_unlocked,
	}
	_pause_menu.show_results()


## Texto de resultados en el idioma actual (el menú lo rearma si se cambia el idioma).
func results_text() -> String:
	var stars: int = result["stars"]
	var text := I18n.t("¡Terminó el turno!") + "\n"
	text += "%s   (%d/4)\n" % [UiTheme.stars_text(stars), stars]
	text += I18n.t("%d puntos") % int(result["score"])
	if result["new_best"]:
		text += "  ·  " + I18n.t("¡RÉCORD!")
	else:
		text += "  ·  " + I18n.t("Récord: %d") % int(result["best"])
	text += "\n" + I18n.t("Entregados: %d   Perdidos: %d") % [int(result["delivered"]), int(result["failed"])]
	text += "   " + I18n.t("Mejor combo: x%d") % int(result["best_combo"])
	if int(result["unlocked"]) > 0:
		text += "\n" + I18n.t("¡Nuevo nivel desbloqueado!")
	return text


# --- Construcción ----------------------------------------------------------------

## Arma piso y estaciones desde el layout. Devuelve el tamaño de la grilla.
func _build_layout() -> Vector2i:
	var rows: Array[String] = []
	for raw_row in level_data.layout.split("\n"):
		var row := raw_row.replace("\r", "")
		if row.strip_edges().is_empty():
			continue
		rows.append(row)

	var height := rows.size()
	var width := 0
	for row in rows:
		width = maxi(width, row.length())

	for z in height:
		var row := rows[z]
		for x in row.length():
			var cell := row[x]
			if cell == " ":
				continue
			var pos := Vector3((x - (width - 1) / 2.0) * CELL, 0.0, (z - (height - 1) / 2.0) * CELL)
			_add_floor_tile(pos, (x + z) % 2 == 0)
			if cell == "S":
				_spawn_points.append(pos)
				continue
			var station := _make_station(cell)
			if station == null:
				continue
			station.position = pos
			station.facing = _facing_for(rows, x, z)
			add_child(station)
			var starting_item := _make_starting_item(cell)
			if starting_item != null:
				starting_item.home = station
				station.place(starting_item)

	KitchenDecor.build(self, rows, width, height, CELL)
	return Vector2i(width, height)


## Hacia dónde mira el frente de una estación: hacia la celda de piso vecina,
## priorizando la que da a la cámara (+Z). Devuelve el giro en Y.
func _facing_for(rows: Array[String], x: int, z: int) -> float:
	for dir in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
		if _is_walkable(rows, x + dir.x, z + dir.y):
			return atan2(float(dir.x), float(dir.y))
	return 0.0


func _is_walkable(rows: Array[String], x: int, z: int) -> bool:
	if z < 0 or z >= rows.size() or x < 0 or x >= rows[z].length():
		return false
	var cell := rows[z][x]
	return cell == "." or cell == "S"


func _make_station(cell: String) -> Station:
	match cell:
		"C", "P", "F":
			return Counter.new()
		"K":
			return ChoppingBoard.new()
		"H", "J":
			return Stove.new()
		"X":
			return TrashBin.new()
		"E":
			return DeliveryWindow.new()
		"R":
			return PlateReturn.new()
	if CRATE_IDS.has(cell):
		var crate := Crate.new()
		crate.ingredient_id = CRATE_IDS[cell]
		return crate
	return null


## Lo que arranca apoyado en la estación (y vuelve ahí si se cae del nivel).
func _make_starting_item(cell: String) -> Item:
	match cell:
		"P":
			return Plate.new()
		"H":
			return Pot.new()
		"J":
			return FryingPan.new()
		"F":
			return Extinguisher.new()
	return null


func _add_floor_tile(pos: Vector3, light: bool) -> void:
	var tile := StaticBody3D.new()
	tile.collision_layer = 1
	tile.collision_mask = 0
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(CELL, 0.2, CELL)
	collision.shape = box
	tile.add_child(collision)
	tile.position = pos + Vector3(0, -0.1, 0)
	add_child(tile)

	# Visual: baldosa de KayKit (0,25 m de alto con la escala) con la cara de arriba en y = 0.
	var model := ModelLib.instance("floor_kitchen_small")
	if model != null:
		model.position = pos + Vector3(0, -0.25, 0)
		add_child(model)
		return
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = box.size
	mesh.mesh = box_mesh
	mesh.material_override = Item.make_mat(
			Color(0.88, 0.86, 0.80) if light else Color(0.78, 0.76, 0.70))
	tile.add_child(mesh)


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.14, 0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.84, 0.95)
	env.ambient_light_energy = 0.75     # con toon, el ambiente "rellena" el lado en sombra
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	# Oclusión ambiental suave: sombritas en uniones de mesadas, debajo de ollas, etc.
	env.ssao_enabled = Settings.ssao
	env.ssao_radius = 0.35
	env.ssao_intensity = 0.9
	env.ssao_power = 1.2
	# Sin glow: hacía que todo lo blanco "sangrara" luz y los bordes se vieran borrosos.
	env.glow_enabled = false
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	world_env.add_to_group("world_environment")
	add_child(world_env)

	# Sol cálido desde arriba-adelante-derecha: sombras cortas que no tapan las mesadas.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, 25, 0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.05
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.5
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 40.0
	sun.add_to_group("sun_lights")
	Settings.apply_to_light(sun)
	add_child(sun)

	# Luz de relleno fría desde atrás (sin sombras) para separar siluetas.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35, 200, 0)
	fill.light_color = Color(0.7, 0.8, 1.0)
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	add_child(fill)


func _build_camera(grid_size: Vector2i) -> void:
	var camera := Camera3D.new()
	camera.fov = 40.0
	var span := maxf(grid_size.x, grid_size.y * 1.7)
	camera.position = Vector3(0, span * 1.05, span * 0.8)
	add_child(camera)
	camera.look_at(Vector3(0, 0, 0.6), Vector3.UP)
	camera.current = true
	camera.add_child(OutlineOverlay.new())

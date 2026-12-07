class_name Station
extends StaticBody3D
## Base de todo lo que ocupa una celda de la cocina y puede tener un item arriba:
## mesadas, cajones, tabla de picar, hornallas, tacho, entrega...
##
## También maneja el fuego: una estación prendida fuego no se puede usar y,
## cada tanto, contagia a una vecina. Se apaga con el matafuego.
##
## El greybox se arma en código. Cuando haya modelos (KayKit), se reemplaza
## _build_body() por instanciar el modelo correspondiente.
## Las subclases usan _station_tick() en vez de _physics_process().

const SIZE := Vector3(0.98, 0.9, 0.98)
const FIRE_SPREAD_TIME := 5.0   ## Segundos que tarda un fuego en contagiar a una vecina.
const NEIGHBOR_DISTANCE := 1.05 ## Solo vecinas en cruz (no diagonales).

var placed_item: Item = null
var body_color := Color(0.62, 0.58, 0.52)
var on_fire := false

var _fire_hp := 0.0
var _spread_timer := 0.0
var _fire_fx: FireFx
var _respawn_queue: Array[Item] = []


func _ready() -> void:
	add_to_group("stations")
	collision_layer = 1
	collision_mask = 0
	_build_body()
	_build_extra()


func _physics_process(delta: float) -> void:
	if multiplayer.is_server():
		_fire_tick(delta)
		_respawn_tick()
	_station_tick(delta)


func _exit_tree() -> void:
	# Los items en cola de respawn todavía no están en el árbol: liberarlos a mano.
	for item in _respawn_queue:
		if is_instance_valid(item):
			item.free()
	_respawn_queue.clear()


# --- Interacción -----------------------------------------------------------------

## ¿Puede quedar apoyado este item acá? (para soltar y para items tirados)
func accepts(_item: Item) -> bool:
	return true


## Un chef con las manos vacías interactúa. Devuelve el item que pasa a sostener, o null.
func take_item(_by: Node) -> Item:
	validate()
	if on_fire or placed_item == null:
		return null
	var item := placed_item
	placed_item = null
	return item


## Un chef que sostiene `item` interactúa.
## Devuelve true si el chef se queda con las manos vacías.
func receive_item(item: Item) -> bool:
	validate()
	if on_fire:
		return false
	if placed_item == null:
		if not accepts(item):
			return false
		place(item)
		return true
	match Combine.apply(placed_item, item):
		Combine.Result.HELD_CONSUMED:
			return true
		Combine.Result.TARGET_CONSUMED:
			placed_item = null
	return false


func place(item: Item) -> void:
	placed_item = item
	item.attach_to(self, Vector3(0, SIZE.y + item.half_height, 0))


## Limpia la referencia si el item apoyado ya no existe.
func validate() -> void:
	if placed_item != null and (not is_instance_valid(placed_item) or placed_item.is_queued_for_deletion()):
		placed_item = null


func get_top_global() -> Vector3:
	return global_position + Vector3(0, SIZE.y, 0)


## Para objetos que se cayeron del nivel: vuelven acá en cuanto haya lugar.
func queue_respawn(item: Item) -> void:
	_respawn_queue.append(item)


# --- Fuego -----------------------------------------------------------------------

func ignite() -> void:
	if on_fire:
		return
	on_fire = true
	_fire_hp = 1.0
	_spread_timer = FIRE_SPREAD_TIME
	_fire_fx = FireFx.new()
	_fire_fx.position.y = SIZE.y
	add_child(_fire_fx)
	PlayerSlots.rumble_all(0.4, 0.8, 0.45)


## Le baja "vida" al fuego. Con 1.0 en total se apaga.
func extinguish(amount: float) -> void:
	if not on_fire:
		return
	_fire_hp -= amount
	if _fire_hp <= 0.0:
		on_fire = false
		if _fire_fx != null:
			_fire_fx.queue_free()
			_fire_fx = null


func _fire_tick(delta: float) -> void:
	if not on_fire:
		return
	_spread_timer -= delta
	if _spread_timer > 0.0:
		return
	_spread_timer = FIRE_SPREAD_TIME
	var candidates: Array[Station] = []
	for node in get_tree().get_nodes_in_group("stations"):
		var station := node as Station
		if station == null or station == self or station.on_fire:
			continue
		if station.global_position.distance_to(global_position) <= NEIGHBOR_DISTANCE:
			candidates.append(station)
	if not candidates.is_empty():
		candidates.pick_random().ignite()


func _respawn_tick() -> void:
	if _respawn_queue.is_empty() or on_fire:
		return
	validate()
	if placed_item == null:
		place(_respawn_queue.pop_front())


# --- Para sobreescribir ----------------------------------------------------------

func _station_tick(_delta: float) -> void:
	pass


## Para que cada estación agregue sus detalles visuales.
func _build_extra() -> void:
	pass


# --- Construcción del greybox ---------------------------------------------------

func _build_body() -> void:
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SIZE
	collision.shape = box
	collision.position.y = SIZE.y / 2.0
	add_child(collision)

	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = SIZE
	mesh.mesh = box_mesh
	mesh.position.y = SIZE.y / 2.0
	mesh.material_override = Item.make_mat(body_color)
	add_child(mesh)


## Cartel en la cara que mira a la cámara (+Z).
func _add_front_label(text: String, color: Color = Color.WHITE) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 56
	label.pixel_size = 0.004
	label.outline_size = 12
	label.modulate = color
	label.position = Vector3(0, SIZE.y * 0.55, SIZE.z / 2.0 + 0.01)
	add_child(label)
	return label

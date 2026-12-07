class_name Station
extends StaticBody3D
## Base de todo lo que ocupa una celda de la cocina y puede tener un item arriba:
## mesadas, cajones, tabla de picar, hornallas, tacho, entrega...
##
## También maneja el fuego: una estación prendida fuego no se puede usar y,
## cada tanto, contagia a una vecina. Se apaga con el matafuego.
##
## Visual: si la estación tiene modelo (KayKit, ver _model_name()), se usa ese;
## si no existe o no está importado, se arma el greybox de siempre.
## El modelo se orienta con `facing` (lo calcula el nivel para que el frente
## mire al piso libre). La colisión es siempre una caja de SIZE.
## Las subclases usan _station_tick() en vez de _physics_process().

const SIZE := Vector3(0.98, 0.5, 0.98)
const FIRE_SPREAD_TIME := 5.0   ## Segundos que tarda un fuego en contagiar a una vecina.
const NEIGHBOR_DISTANCE := 1.05 ## Solo vecinas en cruz (no diagonales).

var placed_item: Item = null
var body_color := Color(0.62, 0.58, 0.52)
var on_fire := false
var facing := 0.0            ## Giro en Y (radianes) del frente del modelo. Lo setea el nivel.
var has_model := false       ## true si se pudo usar el modelo 3D (si no, greybox).
var model_root: Node3D       ## Contiene el modelo (rotado según `facing`); para sumarle detalles.
## Altura de la superficie donde se apoyan las cosas (puede variar según el modelo).
var top_height := SIZE.y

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
	item.attach_to(self, Vector3(0, top_height + item.half_height, 0))


## Limpia la referencia si el item apoyado ya no existe.
func validate() -> void:
	if placed_item != null and (not is_instance_valid(placed_item) or placed_item.is_queued_for_deletion()):
		placed_item = null


func get_top_global() -> Vector3:
	return global_position + Vector3(0, top_height, 0)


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
	_fire_fx.position.y = top_height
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

## Nombre del modelo de ModelLib para esta estación ("" = greybox).
func _model_name() -> String:
	return ""


func _build_body() -> void:
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SIZE
	collision.shape = box
	collision.position.y = SIZE.y / 2.0
	add_child(collision)

	model_root = Node3D.new()
	model_root.rotation.y = facing
	add_child(model_root)
	var model_name := _model_name()
	if not model_name.is_empty():
		var model := ModelLib.instance(model_name)
		if model != null:
			model_root.add_child(model)
			has_model = true
			return

	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = SIZE
	mesh.mesh = box_mesh
	mesh.position.y = SIZE.y / 2.0
	mesh.material_override = Item.make_mat(body_color)
	model_root.add_child(mesh)


## Cartel flotante que siempre mira a la cámara (para las estaciones que no se
## entienden solo con el modelo, como la entrega).
func _add_sign(text: String, color: Color = Color.WHITE) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = 0.004
	label.outline_size = 14
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	label.position = Vector3(0, top_height + 0.75, 0)
	add_child(label)
	return label


## Cartel en la cara que mira a la cámara (+Z). Solo para el greybox.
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

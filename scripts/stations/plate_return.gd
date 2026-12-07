class_name PlateReturn
extends Station
## Devolución de platos: los platos entregados (o caídos) reaparecen acá
## después de unos segundos, de a uno.

const RETURN_DELAY := 3.0

var _pending: Array[float] = []


static func request_plate(tree: SceneTree) -> void:
	var node := tree.get_first_node_in_group("plate_returns")
	if node is PlateReturn:
		(node as PlateReturn).queue_plate()


func _init() -> void:
	body_color = Color(0.45, 0.62, 0.78)


func _ready() -> void:
	super()
	add_to_group("plate_returns")


func accepts(_item: Item) -> bool:
	return false


func queue_plate() -> void:
	_pending.append(RETURN_DELAY)


func _station_tick(delta: float) -> void:
	if not multiplayer.is_server() or _pending.is_empty():
		return
	for i in _pending.size():
		_pending[i] -= delta
	validate()
	if _pending[0] <= 0.0 and placed_item == null and not on_fire:
		_pending.pop_front()
		place(Plate.new())


func _model_name() -> String:
	return "kitchencounter_straight_A"


func _build_extra() -> void:
	if not has_model:
		_add_front_label("PLATOS")
		return
	# Escurridor atrás; los platos que vuelven aparecen adelante.
	var rack := ModelLib.instance("dishrack", 0.55)
	if rack != null:
		rack.position = Vector3(0, SIZE.y, -0.28)
		model_root.add_child(rack)

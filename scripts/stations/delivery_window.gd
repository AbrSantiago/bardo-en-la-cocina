class_name DeliveryWindow
extends Station
## Ventanilla de entrega: recibe platos. Si coinciden con un pedido suman puntos;
## si no, el plato se va igual (como en Overcooked). El plato vuelve por la
## devolución de platos al rato.


func _init() -> void:
	body_color = Color(0.30, 0.55, 0.35)


func accepts(_item: Item) -> bool:
	return false


func receive_item(item: Item) -> bool:
	if on_fire or not (item is Plate):
		return false
	var plate := item as Plate
	var order_manager := get_tree().get_first_node_in_group("order_manager") as OrderManager
	if order_manager != null:
		order_manager.try_deliver(plate.contents)
	plate.queue_free()
	PlateReturn.request_plate(get_tree())
	return true


func _model_name() -> String:
	return "kitchencounter_straight_B"


func _build_extra() -> void:
	if not has_model:
		_add_front_label("ENTREGA")
	# Alfombra verde donde se apoya el plato + campanita + cartel flotante.
	var mat := MeshInstance3D.new()
	var mat_mesh := BoxMesh.new()
	mat_mesh.size = Vector3(0.8, 0.02, 0.8)
	mat.mesh = mat_mesh
	mat.position.y = SIZE.y + 0.01
	mat.material_override = Item.make_mat(Color(0.3, 0.62, 0.35))
	add_child(mat)
	var bell := Props.service_bell()
	bell.position = Vector3(0.3, SIZE.y + 0.02, -0.3)
	model_root.add_child(bell)
	_add_sign("ENTREGA", Color(0.7, 1.0, 0.7))

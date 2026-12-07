class_name Plate
extends Item
## Plato: acumula ingredientes listos o lo que se sirve de una olla/sartén,
## y se entrega en la ventanilla. Una sopa ocupa el plato entero.

const MAX_INGREDIENTS := 3

var contents: Array[String] = []

var _contents_root: Node3D


func _init() -> void:
	half_height = 0.04


## Suma un ingrediente al plato (lo consume). Devuelve false si no entra.
func add_ingredient(ingredient: Ingredient) -> bool:
	if not is_instance_valid(ingredient) or ingredient.is_queued_for_deletion():
		return false
	if _has_soup() or contents.size() >= MAX_INGREDIENTS or not ingredient.is_ready_for_plate():
		return false
	contents.append(ingredient.content_key())
	ingredient.queue_free()
	_refresh_contents()
	return true


## Sirve lo que hay en una olla/sartén lista. Devuelve false si no se pudo.
func take_from_vessel(vessel: CookingVessel) -> bool:
	if not vessel.is_done() or _has_soup():
		return false
	var keys := vessel.result_keys()
	if keys.is_empty():
		return false
	var is_soup := keys[0].begins_with("sopa:")
	if is_soup and not contents.is_empty():
		return false
	if contents.size() + keys.size() > MAX_INGREDIENTS:
		return false
	contents.append_array(keys)
	vessel.empty_contents()
	_refresh_contents()
	return true


func clear_contents() -> void:
	contents.clear()
	_refresh_contents()


func _has_soup() -> bool:
	for key in contents:
		if key.begins_with("sopa:"):
			return true
	return false


func _build_visual() -> void:
	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.3
	cylinder.bottom_radius = 0.24
	cylinder.height = 0.08
	mesh.mesh = cylinder
	mesh.material_override = Item.make_mat(Color(0.96, 0.96, 0.93))
	add_child(mesh)
	_contents_root = Node3D.new()
	_contents_root.position.y = 0.07
	add_child(_contents_root)
	_refresh_contents()


func _make_shape() -> Shape3D:
	var shape := CylinderShape3D.new()
	shape.radius = 0.28
	shape.height = 0.08
	return shape


func _on_fell() -> void:
	PlateReturn.request_plate(get_tree())
	queue_free()


func _refresh_contents() -> void:
	if _contents_root == null:
		return
	for child in _contents_root.get_children():
		child.queue_free()
	for i in contents.size():
		var key := contents[i]
		var piece := MeshInstance3D.new()
		var slice := CylinderMesh.new()
		if key.begins_with("sopa:"):
			slice.top_radius = 0.24
			slice.bottom_radius = 0.2
			slice.height = 0.1
		else:
			slice.top_radius = 0.17 - i * 0.03
			slice.bottom_radius = 0.19 - i * 0.03
			slice.height = 0.05
		piece.mesh = slice
		piece.position.y = i * 0.05
		piece.material_override = Item.make_mat(Ingredients.color_of_key(key))
		_contents_root.add_child(piece)

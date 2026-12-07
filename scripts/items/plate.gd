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
	var model := ModelLib.instance("plate", 1.15)
	if model != null:
		model.position.y = -half_height
		add_child(model)
	else:
		var mesh := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.3
		cylinder.bottom_radius = 0.24
		cylinder.height = 0.08
		mesh.mesh = cylinder
		mesh.material_override = Item.make_mat(Color(0.96, 0.96, 0.93))
		add_child(mesh)
	_contents_root = Node3D.new()
	_contents_root.position.y = 0.03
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
		_contents_root.remove_child(child)
		child.queue_free()
	if contents.is_empty():
		return

	# Hamburguesa armada: un solo modelo en vez de las partes sueltas.
	if contents.has("carne:cocido") and contents.has("pan:crudo"):
		var burger := ModelLib.instance_centered("food_burger", 0.7)
		if burger != null:
			_contents_root.add_child(burger)
			if contents.has("lechuga:picado"):
				var leaf := ModelLib.instance_centered("food_ingredient_lettuce_slice", 0.6)
				if leaf != null:
					leaf.position = Vector3(0.14, 0.0, 0.1)
					_contents_root.add_child(leaf)
			return

	for i in contents.size():
		var key := contents[i]
		if key.begins_with("sopa:"):
			_contents_root.add_child(_soup_bowl(key))
			continue
		var piece := ModelLib.instance_centered(Ingredients.model_for_key(key), 0.6)
		if piece == null:
			piece = _disc(key, i)
		else:
			# Los ingredientes se reparten en el plato en vez de apilarse.
			var angle := TAU * i / maxf(contents.size(), 1.0)
			var radius := 0.0 if contents.size() == 1 else 0.1
			piece.position = Vector3(sin(angle) * radius, 0.0, cos(angle) * radius)
		_contents_root.add_child(piece)


func _soup_bowl(key: String) -> Node3D:
	var bowl := Node3D.new()
	var model := ModelLib.instance_centered("stew_bowl", 0.75)
	var soup := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.17 if model != null else 0.24
	disc.bottom_radius = 0.15 if model != null else 0.2
	disc.height = 0.03 if model != null else 0.1
	soup.mesh = disc
	soup.material_override = Item.make_mat(Ingredients.color_of_key(key))
	if model != null:
		bowl.add_child(model)
		soup.position.y = 0.075
	else:
		soup.position.y = 0.05
	bowl.add_child(soup)
	return bowl


func _disc(key: String, i: int) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	var slice := CylinderMesh.new()
	slice.top_radius = 0.17 - i * 0.03
	slice.bottom_radius = 0.19 - i * 0.03
	slice.height = 0.05
	piece.mesh = slice
	piece.position.y = i * 0.05
	piece.material_override = Item.make_mat(Ingredients.color_of_key(key))
	return piece

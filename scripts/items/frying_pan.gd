class_name FryingPan
extends CookingVessel
## Sartén: 1 ingrediente picado apto para plancha (carne) -> "carne:cocido".


func _init() -> void:
	half_height = 0.05


func cook_time() -> float:
	return 6.0


func max_items() -> int:
	return 1


func accepts_ingredient(ingredient: Ingredient) -> bool:
	return ingredient.state == Ingredient.State.CHOPPED \
		and Ingredients.goes_on_pan(ingredient.ingredient_id)


func result_keys() -> Array[String]:
	return ["%s:cocido" % contents[0]]


func _make_replacement() -> CookingVessel:
	return FryingPan.new()


func _make_shape() -> Shape3D:
	var shape := CylinderShape3D.new()
	shape.radius = 0.28
	shape.height = 0.1
	return shape


func _build_vessel_mesh() -> void:
	var body := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.3
	cylinder.bottom_radius = 0.24
	cylinder.height = 0.08
	body.mesh = cylinder
	body.material_override = Item.make_mat(Color(0.18, 0.18, 0.2))
	add_child(body)
	var handle := MeshInstance3D.new()
	var handle_mesh := BoxMesh.new()
	handle_mesh.size = Vector3(0.35, 0.04, 0.07)
	handle.mesh = handle_mesh
	handle.position = Vector3(0.45, 0.02, 0)
	handle.material_override = Item.make_mat(Color(0.1, 0.1, 0.1))
	add_child(handle)


func _content_color() -> Color:
	var id := contents[0]
	return Ingredients.color_of(id).lerp(Ingredients.cooked_color_of(id), progress)


func _update_content_mesh() -> void:
	var patty := CylinderMesh.new()
	patty.top_radius = 0.17
	patty.bottom_radius = 0.18
	patty.height = 0.06
	_content_mesh.mesh = patty
	_content_mesh.position.y = 0.06

class_name Pot
extends CookingVessel
## Olla: hasta 3 ingredientes picados aptos para olla -> sopa.


var _has_model := false


func _init() -> void:
	half_height = 0.11


func cook_time() -> float:
	return 9.0


func max_items() -> int:
	return 3


func accepts_ingredient(ingredient: Ingredient) -> bool:
	return ingredient.state == Ingredient.State.CHOPPED \
		and Ingredients.goes_in_pot(ingredient.ingredient_id)


func result_keys() -> Array[String]:
	var ids := PackedStringArray(contents)
	ids.sort()
	return ["sopa:" + "+".join(ids)]


func _make_replacement() -> CookingVessel:
	return Pot.new()


func _build_vessel_mesh() -> void:
	var model := ModelLib.instance("pot_A", 0.85)
	if model != null:
		model.position.y = -half_height
		add_child(model)
		_has_model = true
		return
	var body := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.28
	cylinder.bottom_radius = 0.26
	cylinder.height = 0.34
	body.mesh = cylinder
	body.material_override = Item.make_mat(Color(0.32, 0.33, 0.36))
	add_child(body)
	for side in [-1, 1]:
		var handle := MeshInstance3D.new()
		var handle_mesh := BoxMesh.new()
		handle_mesh.size = Vector3(0.1, 0.05, 0.08)
		handle.mesh = handle_mesh
		handle.position = Vector3(0.32 * side, 0.12, 0)
		handle.material_override = Item.make_mat(Color(0.15, 0.15, 0.17))
		add_child(handle)


func _content_color() -> Color:
	var soup := Ingredients.soup_color(contents)
	return soup.lightened(0.35).lerp(soup, progress)


func _update_content_mesh() -> void:
	var disc := CylinderMesh.new()
	var radius := 0.17 if _has_model else 0.25
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.03
	_content_mesh.mesh = disc
	if _has_model:
		_content_mesh.position.y = -half_height + 0.06 + contents.size() * 0.035
	else:
		_content_mesh.position.y = -0.12 + contents.size() * 0.08

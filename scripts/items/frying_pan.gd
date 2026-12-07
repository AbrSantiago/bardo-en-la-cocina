class_name FryingPan
extends CookingVessel
## Sartén: 1 ingrediente picado apto para plancha (carne) -> "carne:cocido".


const PATTY_SCALE := 0.75

var _has_model := false
var _patty: Node3D          ## Modelo de la carne según el estado (cruda / cocida / quemada).
var _patty_model := ""


func _init() -> void:
	half_height = 0.06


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
	var model := ModelLib.instance("pan_A", 0.85)
	if model != null:
		model.position.y = -half_height
		add_child(model)
		_has_model = true
		return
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
	if _has_model and _update_patty_model():
		_content_mesh.visible = false
		return
	var patty := CylinderMesh.new()
	patty.top_radius = 0.17
	patty.bottom_radius = 0.18
	patty.height = 0.06
	_content_mesh.mesh = patty
	_content_mesh.position.y = 0.06


## Muestra el modelo de carne que corresponde al estado. false si no hay modelos.
func _update_patty_model() -> bool:
	var id := contents[0]
	var key := "modelo_crudo_sarten"
	if burnt:
		key = "modelo_quemado"
	elif progress >= 1.0:
		key = "modelo_cocido"
	var model_name := Ingredients.model_for(id, key)
	if model_name == _patty_model and _patty != null:
		return true
	if _patty != null:
		_patty.queue_free()
		_patty = null
	_patty = ModelLib.instance_centered(model_name, PATTY_SCALE)
	_patty_model = model_name
	if _patty == null:
		return false
	_patty.position.y = -half_height + 0.04
	add_child(_patty)
	return true


func empty_contents() -> void:
	super()
	if _patty != null:
		_patty.queue_free()
		_patty = null
		_patty_model = ""

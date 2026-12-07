class_name Ingredient
extends Item
## Ingrediente: arranca crudo y, si es picable, se pica en la tabla.
## Lo que se cocina (olla/sartén) deja de ser un nodo Ingredient: pasa a ser
## parte del contenido del recipiente.

enum State { RAW, CHOPPED }

var ingredient_id := "tomate"
var state := State.RAW
var chop_progress := 0.0   ## 0..1

var _mesh: MeshInstance3D       ## Greybox (si no hay modelo).
var _model_holder: Node3D       ## Modelo 3D del estado actual.

const MODEL_SCALE := 0.85


static func create(id: String) -> Ingredient:
	var ingredient := Ingredient.new()
	ingredient.ingredient_id = id
	return ingredient


func _init() -> void:
	half_height = 0.16


## Clave de contenido, ej. "tomate:picado" o "pan:crudo".
func content_key() -> String:
	return "%s:%s" % [ingredient_id, "picado" if state == State.CHOPPED else "crudo"]


## ¿Se puede poner directo en un plato?
func is_ready_for_plate() -> bool:
	if Ingredients.goes_on_pan(ingredient_id):
		return false  # primero hay que cocinarlo
	if Ingredients.is_choppable(ingredient_id):
		return state == State.CHOPPED
	return true


func add_chop(amount: float) -> void:
	if state != State.RAW or not Ingredients.is_choppable(ingredient_id):
		return
	chop_progress = minf(chop_progress + amount, 1.0)
	if chop_progress >= 1.0:
		state = State.CHOPPED
		_refresh_visual()


func _build_visual() -> void:
	_mesh = MeshInstance3D.new()
	add_child(_mesh)
	_model_holder = Node3D.new()
	_model_holder.position.y = -half_height   # los modelos tienen la base en y = 0
	add_child(_model_holder)
	_refresh_visual()


func _refresh_visual() -> void:
	if _mesh == null:
		return
	for child in _model_holder.get_children():
		_model_holder.remove_child(child)
		child.queue_free()
	var key := "modelo_picado" if state == State.CHOPPED else "modelo"
	var model := ModelLib.instance_centered(Ingredients.model_for(ingredient_id, key), MODEL_SCALE)
	if model != null:
		_model_holder.add_child(model)
		_mesh.visible = false
		return
	_mesh.visible = true
	var color := Ingredients.color_of(ingredient_id)
	if state == State.RAW:
		var sphere := SphereMesh.new()
		sphere.radius = 0.16
		sphere.height = 0.32
		_mesh.mesh = sphere
		_mesh.position = Vector3.ZERO
	else:
		var slice := CylinderMesh.new()
		slice.top_radius = 0.2
		slice.bottom_radius = 0.22
		slice.height = 0.07
		_mesh.mesh = slice
		_mesh.position = Vector3(0, -0.12, 0)
		color = color.lightened(0.15)
	_mesh.material_override = Item.make_mat(color)

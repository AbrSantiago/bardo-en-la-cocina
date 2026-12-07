class_name ChoppingBoard
extends Station
## Tabla de picar: solo acepta ingredientes. Se pica manteniendo "acción"
## con las manos vacías frente a la tabla.

var _bar: ProgressBar3D


func _init() -> void:
	body_color = Color(0.62, 0.58, 0.52)


func accepts(item: Item) -> bool:
	return item is Ingredient


## Pica lo que haya arriba. Devuelve true si efectivamente picó algo (para animar).
func chop(amount: float) -> bool:
	validate()
	if on_fire or not (placed_item is Ingredient):
		return false
	var ingredient := placed_item as Ingredient
	if ingredient.state != Ingredient.State.RAW or not Ingredients.is_choppable(ingredient.ingredient_id):
		return false
	ingredient.add_chop(amount)
	return true


func _process(_delta: float) -> void:
	validate()
	var ingredient := placed_item as Ingredient
	var showing := ingredient != null \
		and ingredient.state == Ingredient.State.RAW \
		and ingredient.chop_progress > 0.0
	_bar.visible = showing
	if showing:
		_bar.set_progress(ingredient.chop_progress)


func _model_name() -> String:
	return "kitchencounter_straight_B"


func _build_extra() -> void:
	var board := ModelLib.instance("cuttingboard", 0.9) if has_model else null
	if board != null:
		board.position.y = SIZE.y
		model_root.add_child(board)
		top_height = SIZE.y + 0.06   # lo picado queda arriba de la tabla
	else:
		var board_box := MeshInstance3D.new()
		var board_mesh := BoxMesh.new()
		board_mesh.size = Vector3(0.7, 0.04, 0.55)
		board_box.mesh = board_mesh
		board_box.position.y = SIZE.y + 0.02
		board_box.material_override = Item.make_mat(Color(0.86, 0.68, 0.45))
		add_child(board_box)
		_add_front_label("PICAR")

	_bar = ProgressBar3D.new()
	_bar.position = Vector3(0, top_height + 0.55, 0.2)
	_bar.visible = false
	add_child(_bar)

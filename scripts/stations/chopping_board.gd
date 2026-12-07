class_name ChoppingBoard
extends Station
## Tabla de picar: solo acepta ingredientes. Se pica manteniendo "acción"
## con las manos vacías frente a la tabla.

const BAR_WIDTH := 0.7

var _bar_root: Node3D
var _bar_fill: MeshInstance3D


func _init() -> void:
	body_color = Color(0.62, 0.58, 0.52)


func accepts(item: Item) -> bool:
	return item is Ingredient


func chop(amount: float) -> void:
	validate()
	if placed_item is Ingredient:
		(placed_item as Ingredient).add_chop(amount)


func _process(_delta: float) -> void:
	validate()
	var ingredient := placed_item as Ingredient
	var showing := ingredient != null \
		and ingredient.state == Ingredient.State.RAW \
		and ingredient.chop_progress > 0.0
	_bar_root.visible = showing
	if showing:
		var p := ingredient.chop_progress
		_bar_fill.scale.x = maxf(p, 0.001)
		_bar_fill.position.x = -BAR_WIDTH / 2.0 * (1.0 - p)


func _build_extra() -> void:
	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(0.7, 0.04, 0.55)
	board.mesh = board_mesh
	board.position.y = SIZE.y + 0.02
	board.material_override = Item.make_mat(Color(0.86, 0.68, 0.45))
	add_child(board)
	_add_front_label("PICAR")

	# Barra de progreso (fondo + relleno)
	_bar_root = Node3D.new()
	_bar_root.position = Vector3(0, SIZE.y + 0.55, 0.2)
	_bar_root.visible = false
	add_child(_bar_root)
	var bg := MeshInstance3D.new()
	var bg_mesh := BoxMesh.new()
	bg_mesh.size = Vector3(BAR_WIDTH + 0.06, 0.1, 0.04)
	bg.mesh = bg_mesh
	bg.material_override = Item.make_mat(Color(0.1, 0.1, 0.1))
	_bar_root.add_child(bg)
	_bar_fill = MeshInstance3D.new()
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(BAR_WIDTH, 0.07, 0.05)
	_bar_fill.mesh = fill_mesh
	var fill_mat := Item.make_mat(Color(0.35, 0.9, 0.35))
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bar_fill.material_override = fill_mat
	_bar_root.add_child(_bar_fill)

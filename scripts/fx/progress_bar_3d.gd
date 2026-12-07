class_name ProgressBar3D
extends Node3D
## Barrita de progreso 3D (fondo oscuro + relleno de color), para picar y cocinar.

const WIDTH := 0.7

var _fill: MeshInstance3D
var _fill_mat: StandardMaterial3D


func _ready() -> void:
	var bg := MeshInstance3D.new()
	var bg_mesh := BoxMesh.new()
	bg_mesh.size = Vector3(WIDTH + 0.06, 0.1, 0.04)
	bg.mesh = bg_mesh
	bg.material_override = Item.make_mat(Color(0.1, 0.1, 0.1))
	add_child(bg)

	_fill = MeshInstance3D.new()
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(WIDTH, 0.07, 0.05)
	_fill.mesh = fill_mesh
	_fill_mat = Item.make_mat(Color(0.35, 0.9, 0.35))
	_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fill.material_override = _fill_mat
	add_child(_fill)


func set_progress(value: float, color: Color = Color(0.35, 0.9, 0.35)) -> void:
	if _fill == null:
		return
	var p := clampf(value, 0.0, 1.0)
	_fill.scale.x = maxf(p, 0.001)
	_fill.position.x = -WIDTH / 2.0 * (1.0 - p)
	_fill_mat.albedo_color = color

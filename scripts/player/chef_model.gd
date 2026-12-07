class_name ChefModel
extends Node3D
## Aspecto visual de un cocinero (greybox), con el origen a la altura de los pies
## y mirando hacia -Z. Lo usan el Chef en partida y la vista previa del lobby.

var style_index := 0
var color := Color.WHITE


static func create(p_style: int, p_color: Color) -> ChefModel:
	var model := ChefModel.new()
	model.style_index = p_style
	model.color = p_color
	return model


func _ready() -> void:
	rebuild()


func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var style := ChefStyles.style(style_index)
	var height: float = style["height"]
	var radius: float = style["radius"]
	var skin := Color(1.0, 0.76, 0.62)
	var white := Color(0.97, 0.97, 0.97)

	# Cuerpo
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = radius
	body_mesh.height = maxf(height, radius * 2.0)
	_add_mesh(body_mesh, Vector3(0, height / 2.0, 0), color)

	# Delantal
	var apron := BoxMesh.new()
	apron.size = Vector3(radius * 1.3, height * 0.45, 0.04)
	_add_mesh(apron, Vector3(0, height * 0.38, -radius * 0.92), white)

	# Nariz
	var nose := SphereMesh.new()
	nose.radius = 0.09
	nose.height = 0.18
	_add_mesh(nose, Vector3(0, height * 0.78, -radius), skin)

	if style.get("mustache", false):
		var mustache := BoxMesh.new()
		mustache.size = Vector3(0.22, 0.05, 0.06)
		_add_mesh(mustache, Vector3(0, height * 0.72, -radius - 0.02), Color(0.25, 0.15, 0.08))

	var top := height
	match style.get("hat", "toque"):
		"toque":
			var hat := CylinderMesh.new()
			hat.top_radius = radius * 0.85
			hat.bottom_radius = radius * 0.62
			hat.height = 0.35
			_add_mesh(hat, Vector3(0, top + 0.15, 0), white)
		"cap":
			var cap := SphereMesh.new()
			cap.radius = radius * 0.95
			cap.height = radius * 0.95
			cap.is_hemisphere = true
			_add_mesh(cap, Vector3(0, top - 0.12, 0), color.darkened(0.45))
			var visor := BoxMesh.new()
			visor.size = Vector3(radius * 1.2, 0.03, radius * 0.9)
			_add_mesh(visor, Vector3(0, top - 0.1, -radius * 0.85), color.darkened(0.45))
		"headband":
			var band := TorusMesh.new()
			band.inner_radius = radius * 0.92
			band.outer_radius = radius * 1.05
			_add_mesh(band, Vector3(0, top - 0.2, 0), white)
		_:
			pass


func _add_mesh(mesh: Mesh, pos: Vector3, mesh_color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = Item.make_mat(mesh_color)
	add_child(instance)
	return instance

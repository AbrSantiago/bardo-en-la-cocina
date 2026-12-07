class_name Props
extends RefCounted
## Objetos que no vienen en KayKit (tacho, campana, matafuego), armados con
## primitivas de pocas caras para que peguen con el estilo low-poly del pack.
## Todos con la base en y = 0 y el frente hacia -Z.

const SIDES := 10   ## Pocas caras = look facetado como KayKit.


## Tacho de basura con tapa a vaivén. `height` = alto total.
static func trash_bin(height: float) -> Node3D:
	var root := Node3D.new()
	var body_color := Color(0.42, 0.47, 0.52)
	var dark := Color(0.25, 0.28, 0.31)

	var body := _cylinder(0.36, 0.3, height * 0.86, body_color)
	body.position.y = height * 0.43
	root.add_child(body)

	var rim := _cylinder(0.38, 0.38, 0.05, dark)
	rim.position.y = height * 0.86
	root.add_child(rim)

	var lid := _cylinder(0.37, 0.37, 0.04, body_color.lightened(0.1))
	lid.position.y = height * 0.92
	lid.rotation.x = deg_to_rad(-12)
	root.add_child(lid)

	var handle := _box(Vector3(0.18, 0.04, 0.05), dark)
	handle.position = Vector3(0, height * 0.96, 0.05)
	handle.rotation.x = deg_to_rad(-12)
	root.add_child(handle)

	# Bandas verticales para que no sea un cilindro liso.
	for i in 4:
		var band := _box(Vector3(0.05, height * 0.7, 0.03), dark)
		var angle := TAU * i / 4.0 + PI / 4.0
		band.position = Vector3(sin(angle) * 0.33, height * 0.45, cos(angle) * 0.33)
		band.rotation.y = angle
		root.add_child(band)
	return root


## Campanita de mostrador ("¡ding!").
static func service_bell() -> Node3D:
	var root := Node3D.new()
	var base := _cylinder(0.11, 0.12, 0.025, Color(0.2, 0.2, 0.22))
	base.position.y = 0.0125
	root.add_child(base)
	var dome := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.085
	sphere.height = 0.085
	sphere.is_hemisphere = true
	sphere.radial_segments = SIDES
	sphere.rings = 3
	dome.mesh = sphere
	dome.position.y = 0.025
	dome.material_override = _metal(Color(0.95, 0.78, 0.3))
	root.add_child(dome)
	var knob := _cylinder(0.015, 0.015, 0.03, Color(0.2, 0.2, 0.22))
	knob.position.y = 0.125
	root.add_child(knob)
	return root


## Matafuego: cuerpo rojo, manija, manguera y boquilla apuntando a -Z.
static func extinguisher() -> Node3D:
	var root := Node3D.new()
	var red := Color(0.86, 0.12, 0.12)
	var black := Color(0.12, 0.12, 0.13)
	var body := _cylinder(0.11, 0.12, 0.38, red)
	body.position.y = 0.19
	root.add_child(body)
	var top := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.11
	dome.height = 0.11
	dome.is_hemisphere = true
	dome.radial_segments = SIDES
	dome.rings = 3
	top.mesh = dome
	top.position.y = 0.38
	top.material_override = Item.make_mat(red)
	root.add_child(top)
	var valve := _cylinder(0.03, 0.03, 0.07, black)
	valve.position.y = 0.48
	root.add_child(valve)
	var handle := _box(Vector3(0.05, 0.03, 0.16), black)
	handle.position = Vector3(0, 0.52, 0.03)
	root.add_child(handle)
	var hose := _box(Vector3(0.035, 0.035, 0.18), black)
	hose.position = Vector3(0, 0.47, -0.1)
	hose.rotation.x = deg_to_rad(15)
	root.add_child(hose)
	var nozzle := _cylinder(0.025, 0.04, 0.07, black)
	nozzle.position = Vector3(0, 0.44, -0.2)
	nozzle.rotation.x = deg_to_rad(90)
	root.add_child(nozzle)
	var label := _box(Vector3(0.16, 0.12, 0.01), Color(0.95, 0.95, 0.9))
	label.position = Vector3(0, 0.2, -0.12)
	root.add_child(label)
	return root


# --- Primitivas --------------------------------------------------------------------

static func _cylinder(top_radius: float, bottom_radius: float, height: float, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = SIDES
	mesh.rings = 1
	instance.mesh = mesh
	instance.material_override = Item.make_mat(color)
	return instance


static func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = Item.make_mat(color)
	return instance


static func _metal(color: Color) -> StandardMaterial3D:
	var mat := Item.make_mat(color)
	mat.metallic = 0.8
	mat.roughness = 0.3
	return mat

class_name ChefModel
extends Node3D
## Aspecto de un cocinero, estilo Overcooked: cuerpo y cabeza en una pieza,
## sin brazos, con manos y pies sueltos que anima ChefAnimator.
## Origen a la altura de los pies, mirando hacia -Z.
##
## Partes expuestas para animar (se recrean en rebuild()):
##   body_pivot  cuerpo + cabeza + gorro (pivotea en los pies: squash, rebote, inclinación)
##   head        cabeza (dentro de body_pivot)
##   hand_l / hand_r, foot_l / foot_r
## Medidas útiles: shoulder_y (altura de las manos en reposo), body_radius.

const SKIN := Color(1.0, 0.8, 0.66)
const WHITE := Color(0.97, 0.97, 0.97)
const DARK := Color(0.1, 0.09, 0.09)
const SEGMENTS := 16   ## Caras de las esferas/cilindros: suave pero liviano.

var style_index := 0
var color := Color.WHITE

var body_pivot: Node3D
var head: Node3D
var hand_l: Node3D
var hand_r: Node3D
var foot_l: Node3D
var foot_r: Node3D
var shoulder_y := 0.45
var body_radius := 0.32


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
	body_radius = style["radius"]
	var torso_height := height * 0.6
	var head_radius := height * 0.22
	var torso_bottom := 0.08
	shoulder_y = torso_bottom + torso_height * 0.55

	body_pivot = Node3D.new()
	add_child(body_pivot)

	# --- Cuerpo (chaqueta del color del jugador) + delantal ---
	var torso := CapsuleMesh.new()
	torso.radius = body_radius
	torso.height = maxf(torso_height, body_radius * 2.0)
	torso.radial_segments = SEGMENTS
	torso.rings = 6
	_add(body_pivot, torso, Vector3(0, torso_bottom + torso.height / 2.0, 0), color)

	# Delantal: panel fino al frente (con bolsillo).
	var apron := BoxMesh.new()
	apron.size = Vector3(body_radius * 1.2, torso_height * 0.55, 0.05)
	var apron_y := torso_bottom + torso_height * 0.32
	_add(body_pivot, apron, Vector3(0, apron_y, -body_radius * 0.92), WHITE)
	var pocket := BoxMesh.new()
	pocket.size = Vector3(body_radius * 0.55, torso_height * 0.14, 0.02)
	_add(body_pivot, pocket, Vector3(0, apron_y - torso_height * 0.06, -body_radius * 0.92 - 0.03), WHITE.darkened(0.12))

	var belt := TorusMesh.new()
	belt.inner_radius = body_radius * 0.96
	belt.outer_radius = body_radius * 1.06
	belt.rings = SEGMENTS
	_add(body_pivot, belt, Vector3(0, torso_bottom + torso_height * 0.55, 0), color.darkened(0.35))

	# --- Cabeza ---
	head = Node3D.new()
	head.position.y = torso_bottom + torso_height * 0.92 + head_radius * 0.85
	body_pivot.add_child(head)
	var skull := SphereMesh.new()
	skull.radius = head_radius
	skull.height = head_radius * 2.0
	skull.radial_segments = SEGMENTS
	skull.rings = 10
	_add(head, skull, Vector3.ZERO, SKIN)

	for side in [-1.0, 1.0]:
		var eye := SphereMesh.new()
		eye.radius = head_radius * 0.13
		eye.height = head_radius * 0.26
		var eye_node := _add(head, eye, Vector3(side * head_radius * 0.36, head_radius * 0.18, -head_radius * 0.9), DARK)
		eye_node.scale = Vector3(1.0, 1.25, 0.5)
		var cheek := SphereMesh.new()
		cheek.radius = head_radius * 0.12
		cheek.height = head_radius * 0.24
		var cheek_node := _add(head, cheek, Vector3(side * head_radius * 0.55, -head_radius * 0.12, -head_radius * 0.8), Color(1.0, 0.6, 0.55))
		cheek_node.scale = Vector3(1.0, 0.7, 0.4)

	var nose := SphereMesh.new()
	nose.radius = head_radius * 0.16
	nose.height = head_radius * 0.32
	_add(head, nose, Vector3(0, -head_radius * 0.02, -head_radius * 1.0), SKIN.darkened(0.08))

	if style.get("mustache", false):
		for side in [-1.0, 1.0]:
			var tuft := CapsuleMesh.new()
			tuft.radius = head_radius * 0.09
			tuft.height = head_radius * 0.55
			var tuft_node := _add(head, tuft, Vector3(side * head_radius * 0.2, -head_radius * 0.22, -head_radius * 0.93), Color(0.3, 0.17, 0.08))
			tuft_node.rotation.z = side * deg_to_rad(65)

	_build_hat(String(style.get("hat", "toque")), head_radius)

	# --- Manos y pies sueltos ---
	hand_l = _make_hand()
	hand_r = _make_hand()
	foot_l = _make_foot()
	foot_r = _make_foot()
	hand_l.position = Vector3(-body_radius - 0.08, shoulder_y, -0.05)
	hand_r.position = Vector3(body_radius + 0.08, shoulder_y, -0.05)
	foot_l.position = Vector3(-body_radius * 0.45, 0.05, 0)
	foot_r.position = Vector3(body_radius * 0.45, 0.05, 0)


func _build_hat(hat: String, head_radius: float) -> void:
	var top := head_radius
	match hat:
		"toque":
			var band := CylinderMesh.new()
			band.top_radius = head_radius * 0.82
			band.bottom_radius = head_radius * 0.78
			band.height = head_radius * 0.75
			band.radial_segments = SEGMENTS
			_add(head, band, Vector3(0, top + head_radius * 0.2, 0), WHITE)
			var puff := SphereMesh.new()
			puff.radius = head_radius * 1.0
			puff.height = head_radius * 1.3
			puff.radial_segments = SEGMENTS
			_add(head, puff, Vector3(0, top + head_radius * 0.75, 0), WHITE)
		"cap":
			var cap := SphereMesh.new()
			cap.radius = head_radius * 1.04
			cap.height = head_radius * 1.04
			cap.is_hemisphere = true
			cap.radial_segments = SEGMENTS
			_add(head, cap, Vector3(0, head_radius * 0.15, 0), color.darkened(0.45))
			var visor := CylinderMesh.new()
			visor.top_radius = head_radius * 0.6
			visor.bottom_radius = head_radius * 0.6
			visor.height = 0.025
			visor.radial_segments = SEGMENTS
			var visor_node := _add(head, visor, Vector3(0, head_radius * 0.2, -head_radius * 0.85), color.darkened(0.45))
			visor_node.scale = Vector3(1.0, 1.0, 0.8)
		"headband":
			var band := TorusMesh.new()
			band.inner_radius = head_radius * 0.92
			band.outer_radius = head_radius * 1.08
			band.rings = SEGMENTS
			var band_node := _add(head, band, Vector3(0, head_radius * 0.45, 0), WHITE)
			band_node.rotation.x = deg_to_rad(-8)
			var stripe := TorusMesh.new()
			stripe.inner_radius = head_radius * 0.95
			stripe.outer_radius = head_radius * 1.09
			stripe.rings = SEGMENTS
			var stripe_node := _add(head, stripe, Vector3(0, head_radius * 0.45, 0), color)
			stripe_node.scale = Vector3(1.0, 0.35, 1.0)
			stripe_node.rotation.x = deg_to_rad(-8)
		_:
			# Pelado: tres pelos rebeldes.
			for i in 3:
				var hair := CapsuleMesh.new()
				hair.radius = 0.012
				hair.height = head_radius * 0.5
				var hair_node := _add(head, hair, Vector3((i - 1) * 0.04, top + head_radius * 0.15, 0), Color(0.3, 0.17, 0.08))
				hair_node.rotation.z = (i - 1) * 0.35


func _make_hand() -> Node3D:
	var hand := Node3D.new()
	var glove := SphereMesh.new()
	glove.radius = 0.085
	glove.height = 0.17
	glove.radial_segments = SEGMENTS
	glove.rings = 8
	var glove_node := _add(hand, glove, Vector3.ZERO, WHITE)
	glove_node.scale = Vector3(1.0, 0.9, 1.1)
	var cuff := TorusMesh.new()
	cuff.inner_radius = 0.06
	cuff.outer_radius = 0.085
	cuff.rings = 10
	var cuff_node := _add(hand, cuff, Vector3(0, 0, 0.065), color)
	cuff_node.rotation.x = deg_to_rad(90)
	add_child(hand)
	return hand


func _make_foot() -> Node3D:
	var foot := Node3D.new()
	var shoe := SphereMesh.new()
	shoe.radius = 0.08
	shoe.height = 0.16
	shoe.radial_segments = SEGMENTS
	var shoe_node := _add(foot, shoe, Vector3(0, 0, -0.03), Color(0.22, 0.16, 0.12))
	shoe_node.scale = Vector3(1.0, 0.6, 1.5)
	add_child(foot)
	return foot


func _add(parent: Node3D, mesh: Mesh, pos: Vector3, mesh_color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = Item.make_mat(mesh_color)
	parent.add_child(instance)
	return instance

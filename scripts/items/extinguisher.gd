class_name Extinguisher
extends Item
## Matafuego: en la mano, mantener "acción" tira espuma hacia adelante y apaga
## las estaciones prendidas fuego dentro de un cono. No se puede tirar.

const RANGE := 2.6         ## Metros.
const CONE_DEG := 35.0     ## Medio ángulo del cono.
const POWER := 1.4         ## "Vida" de fuego que apaga por segundo (un fuego tiene 1.0).
const SPRAY_LINGER := 0.1  ## Para que las partículas no titilen entre frames.

var _particles: CPUParticles3D
var _spray_time := 0.0


func _init() -> void:
	half_height = 0.25


## Lo llama el chef cada frame de física mientras mantiene "acción".
func spray(user: Node3D, delta: float) -> void:
	_spray_time = SPRAY_LINGER
	if not multiplayer.is_server():
		return
	var origin := user.global_position
	var forward := -user.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	for node in get_tree().get_nodes_in_group("stations"):
		var station := node as Station
		if station == null or not station.on_fire:
			continue
		var to_station := station.global_position - origin
		to_station.y = 0.0
		var dist := to_station.length()
		if dist > RANGE:
			continue
		if dist > 0.01 and rad_to_deg(forward.angle_to(to_station / dist)) > CONE_DEG:
			continue
		station.extinguish(POWER * delta)


func _process(delta: float) -> void:
	_spray_time = maxf(_spray_time - delta, 0.0)
	if _particles != null:
		_particles.emitting = _spray_time > 0.0


func _on_fell() -> void:
	if is_instance_valid(home):
		var replacement := Extinguisher.new()
		replacement.home = home
		home.queue_respawn(replacement)
	queue_free()


func _build_visual() -> void:
	var body := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.11
	cylinder.bottom_radius = 0.12
	cylinder.height = 0.45
	body.mesh = cylinder
	body.material_override = Item.make_mat(Color(0.85, 0.1, 0.1))
	add_child(body)

	var nozzle := MeshInstance3D.new()
	var nozzle_mesh := BoxMesh.new()
	nozzle_mesh.size = Vector3(0.06, 0.06, 0.22)
	nozzle.mesh = nozzle_mesh
	nozzle.position = Vector3(0, 0.2, -0.12)
	nozzle.material_override = Item.make_mat(Color(0.1, 0.1, 0.1))
	add_child(nozzle)

	_particles = CPUParticles3D.new()
	_particles.position = Vector3(0, 0.2, -0.25)
	_particles.emitting = false
	_particles.local_coords = false
	_particles.amount = 48
	_particles.lifetime = 0.45
	var puff := SphereMesh.new()
	puff.radius = 0.07
	puff.height = 0.14
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	puff.material = mat
	_particles.mesh = puff
	_particles.direction = Vector3(0, 0, -1)
	_particles.spread = 14.0
	_particles.gravity = Vector3(0, -1.0, 0)
	_particles.initial_velocity_min = 4.5
	_particles.initial_velocity_max = 6.0
	_particles.scale_amount_min = 1.0
	_particles.scale_amount_max = 2.5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.9))
	ramp.set_color(1, Color(0.85, 0.9, 0.95, 0.0))
	_particles.color_ramp = ramp
	add_child(_particles)


func _make_shape() -> Shape3D:
	var shape := CylinderShape3D.new()
	shape.radius = 0.12
	shape.height = 0.45
	return shape

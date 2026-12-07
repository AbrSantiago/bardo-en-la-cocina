class_name FireFx
extends Node3D
## Fuego greybox: partículas naranjas que suben + una luz que titila.

var _light: OmniLight3D
var _time := 0.0


func _ready() -> void:
	var particles := CPUParticles3D.new()
	particles.amount = 28
	particles.lifetime = 0.7
	var sphere := SphereMesh.new()
	sphere.radius = 0.08
	sphere.height = 0.16
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	sphere.material = mat
	particles.mesh = sphere
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(0.35, 0.05, 0.35)
	particles.direction = Vector3.UP
	particles.spread = 15.0
	particles.gravity = Vector3(0, 2.5, 0)
	particles.initial_velocity_min = 0.6
	particles.initial_velocity_max = 1.4
	particles.scale_amount_min = 0.8
	particles.scale_amount_max = 1.8
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.85, 0.25, 1.0))
	ramp.set_color(1, Color(0.9, 0.15, 0.05, 0.0))
	particles.color_ramp = ramp
	add_child(particles)

	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.5, 0.2)
	_light.light_energy = 2.0
	_light.omni_range = 2.5
	_light.position.y = 0.4
	add_child(_light)


func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = 1.8 + sin(_time * 23.0) * 0.3 + sin(_time * 7.0) * 0.3

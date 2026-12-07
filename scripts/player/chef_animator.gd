class_name ChefAnimator
extends Node
## Animación procedural del cocinero (sin esqueleto): mueve el cuerpo, las manos
## y los pies de un ChefModel según lo que esté haciendo el Chef.
##
## Lee el estado del Chef cada frame (velocidad, si carga algo, si pica...) y
## recibe "pulsos" para los gestos cortos: pulse("dash"), pulse("throw"), pulse("grab").
## Sin Chef (vista previa del lobby) hace solo la animación de reposo.
##
## Todo es visual: corre en _process y no toca la física.

const WALK_FREQ := 2.3        ## Pasos por metro, aprox.
const BOB := 0.06             ## Rebote al caminar.
const LEAN := 0.16            ## Inclinación hacia adelante al correr (radianes).
const WADDLE := 0.08          ## Bamboleo lateral (radianes).
const STEP_LENGTH := 0.12
const STEP_LIFT := 0.06
const HAND_SPEED := 18.0      ## Qué tan rápido siguen las manos a su objetivo.

var model: ChefModel
var chef: Chef                ## null en la vista previa del lobby.

var _time := 0.0
var _phase := 0.0
var _squash := 0.0            ## Pulso de squash & stretch (dash, sumarse).
var _throw := 0.0
var _pop := 0.0               ## Pulso de "agarré/solté algo".


func pulse(kind: String) -> void:
	match kind:
		"dash":
			_squash = 1.0
		"throw":
			_throw = 1.0
		"grab":
			_pop = 1.0
		"hop":
			_squash = 0.7
			_pop = 1.0


func _process(delta: float) -> void:
	if model == null or model.body_pivot == null:
		return
	_time += delta
	_squash = maxf(_squash - delta * 4.0, 0.0)
	_throw = maxf(_throw - delta * 5.0, 0.0)
	_pop = maxf(_pop - delta * 6.0, 0.0)

	var speed := 0.0
	var holding := false
	var chopping := false
	var spraying := false
	var dashing := false
	var celebrating := false
	if chef != null:
		speed = Vector2(chef.velocity.x, chef.velocity.z).length()
		holding = chef.held_item != null and is_instance_valid(chef.held_item)
		chopping = chef.is_chopping
		spraying = chef.is_spraying
		dashing = chef.is_dashing()
		celebrating = chef.frozen
	var move := clampf(speed / Chef.SPEED, 0.0, 1.0)
	if move > 0.05:
		_phase += delta * speed * WALK_FREQ * PI
	else:
		_phase = lerpf(_phase, roundf(_phase / PI) * PI, minf(delta * 8.0, 1.0))  # pies juntos al frenar

	_animate_body(move, dashing, celebrating)
	_animate_feet(move)
	_animate_hands(delta, move, holding, chopping, spraying, celebrating)


func _animate_body(move: float, dashing: bool, celebrating: bool) -> void:
	var pivot := model.body_pivot
	var breathe := sin(_time * 2.4) * 0.018
	var bob := absf(sin(_phase)) * BOB * move
	if celebrating:
		bob = absf(sin(_time * 7.0)) * 0.12   # saltitos de festejo

	# Squash & stretch: pulso (aplasta) + estirado mientras dura el dash.
	var squash := _squash * 0.22
	var stretch := 0.18 if dashing else 0.0
	pivot.scale = Vector3(
		1.0 - breathe * 0.5 + squash * 0.6 - stretch * 0.4,
		1.0 + breathe - squash - stretch * 0.3,
		1.0 - breathe * 0.5 + squash * 0.6 + stretch)
	pivot.position.y = bob
	pivot.rotation.x = -LEAN * move - (0.15 if dashing else 0.0)
	pivot.rotation.z = sin(_phase) * WADDLE * move
	model.head.rotation.z = -sin(_phase) * WADDLE * 0.5 * move   # la cabeza compensa un poco


func _animate_feet(move: float) -> void:
	for i in 2:
		var foot := model.foot_l if i == 0 else model.foot_r
		var phase := _phase + PI * i
		var side := -1.0 if i == 0 else 1.0
		foot.position = Vector3(
			side * model.body_radius * 0.45,
			0.05 + maxf(sin(phase), 0.0) * STEP_LIFT * move,
			-cos(phase) * STEP_LENGTH * move)


func _animate_hands(delta: float, move: float, holding: bool, chopping: bool,
		spraying: bool, celebrating: bool) -> void:
	var shoulder := model.shoulder_y + model.body_pivot.position.y
	var side_x := model.body_radius + 0.08
	var targets: Array[Vector3] = []
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var target: Vector3
		if celebrating:
			# Brazos arriba agitando.
			target = Vector3(side * (side_x + 0.05), shoulder + 0.45 + sin(_time * 12.0 + i * PI) * 0.06, -0.05)
		elif chopping:
			# Picando: manos adelante subiendo y bajando alternadas.
			var chop := absf(sin(_time * 16.0 + i * PI * 0.5))
			target = Vector3(side * 0.16, model.shoulder_y + 0.02 + chop * 0.14, -model.body_radius - 0.2)
		elif holding or spraying:
			# Cargando: las dos manos abajo del item (en la "mano" del Chef).
			target = Vector3(side * 0.22, Chef.HAND_POS.y - 0.08, Chef.HAND_POS.z + 0.05)
			if spraying:
				target += Vector3(randf_range(-0.01, 0.01), randf_range(-0.01, 0.01), 0.0)
		else:
			# Balanceo opuesto a los pies al caminar; leve vaivén quieto.
			var swing := sin(_phase + PI * i) * 0.14 * move
			var idle := sin(_time * 2.4 + i) * 0.015
			target = Vector3(side * side_x, shoulder + idle, -0.05 + swing)
		if _throw > 0.0:
			target += Vector3(0.0, 0.12 * _throw, -0.25 * _throw)
		targets.append(target)

	var weight := 1.0 - exp(-HAND_SPEED * delta)
	model.hand_l.position = model.hand_l.position.lerp(targets[0], weight)
	model.hand_r.position = model.hand_r.position.lerp(targets[1], weight)
	var hand_scale := Vector3.ONE * (1.0 + _pop * 0.35)
	model.hand_l.scale = hand_scale
	model.hand_r.scale = hand_scale

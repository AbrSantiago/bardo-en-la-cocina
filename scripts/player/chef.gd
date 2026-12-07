class_name Chef
extends CharacterBody3D
## Cocinero controlado por un slot de PlayerSlots.
##
## Lee su input SOLO de PlayerSlots.get_input(slot) y solo simula en el host
## (multiplayer.is_server(): en partida local siempre es true).
## El greybox se arma en código; con modelo real se reemplaza _build_body().

const SPEED := 5.0
const ACCEL := 45.0
const TURN_SPEED := 16.0
const DASH_SPEED := 13.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 0.55
const THROW_SPEED := 9.5
const THROW_UP := 2.0
const CHOP_RATE := 0.8          ## Progreso por segundo: ~1,25 s por ingrediente.
const GRAVITY := 22.0
const FALL_LIMIT := -8.0
const RESPAWN_TIME := 2.5
const HAND_POS := Vector3(0, 0.8, -0.5)
const REACH_POS := Vector3(0, 0.6, -0.75)
const REACH_RADIUS := 0.45
## Alto de la zona de alcance: va del piso (platos y sartenes son muy bajos)
## hasta arriba de las mesadas.
const REACH_HEIGHT := 1.3

var slot := 0
var color := Color.WHITE
var style := 0                  ## Índice en ChefStyles.STYLES.
var spawn_point := Vector3.ZERO
var items_root: Node3D          ## Dónde quedan los items sueltos.
var held_item: Item = null
var frozen := false             ## true al terminar la partida.
var is_chopping := false        ## Para la animación (lo actualiza la física cada frame).
var is_spraying := false

var _hand: Node3D
var _reach: Area3D
var _cursor: MeshInstance3D
var _target: Node3D = null
var _dash_timer := 0.0
var _animator: ChefAnimator
var _dash_cooldown := 0.0
var _respawn_timer := 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 2
	_build_body()
	_build_hand_and_reach()
	_build_cursor()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return

	if _respawn_timer > 0.0:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn()
		return

	var inp: SlotInput = PlayerSlots.get_input(slot)
	var move := Vector3.ZERO if frozen else Vector3(inp.move.x, 0.0, inp.move.y)

	_update_movement(move, inp, delta)
	_update_target()

	is_chopping = false
	is_spraying = false
	if not frozen:
		if inp.grab_pressed:
			_interact()
		if inp.action_pressed and held_item is Ingredient:
			_throw()
		elif inp.action_held and held_item is Extinguisher:
			(held_item as Extinguisher).spray(self, delta)
			is_spraying = true
		elif inp.action_held and held_item == null and _target is ChoppingBoard:
			is_chopping = (_target as ChoppingBoard).chop(CHOP_RATE * delta)

	if global_position.y < FALL_LIMIT:
		_fall()


# --- Movimiento ------------------------------------------------------------------

func _update_movement(move: Vector3, inp: SlotInput, delta: float) -> void:
	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)
	if _dash_timer > 0.0:
		_dash_timer -= delta
	else:
		var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(move * SPEED, ACCEL * delta)
		velocity.x = horizontal.x
		velocity.z = horizontal.z
		if not frozen and inp.dash_pressed and _dash_cooldown <= 0.0:
			var dir := move.normalized() if move.length() > 0.1 else -global_transform.basis.z
			velocity.x = dir.x * DASH_SPEED
			velocity.z = dir.z * DASH_SPEED
			_dash_timer = DASH_TIME
			if _animator != null:
				_animator.pulse("dash")
			_dash_cooldown = DASH_COOLDOWN
			PlayerSlots.rumble(slot, 0.35, 0.0, 0.08)

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta

	if move.length() > 0.1:
		var target_yaw := atan2(-move.x, -move.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(TURN_SPEED * delta, 1.0))

	move_and_slide()


# --- Interacción -----------------------------------------------------------------

## Elige lo más cercano frente al chef: una estación o un item suelto.
func _update_target() -> void:
	var reach_point := global_transform * REACH_POS
	var best: Node3D = null
	var best_dist := INF
	for body in _reach.get_overlapping_bodies():
		var candidate := body as Node3D
		if candidate == null or candidate == held_item:
			continue
		if not (candidate is Station or (candidate is Item and (candidate as Item).holder == null)):
			continue
		var d := Vector2(candidate.global_position.x - reach_point.x,
				candidate.global_position.z - reach_point.z).length()
		if d < best_dist:
			best_dist = d
			best = candidate
	_target = best

	_cursor.visible = _target != null and not frozen
	if _cursor.visible:
		if _target is Station:
			_cursor.global_position = (_target as Station).get_top_global() + Vector3(0, 0.02, 0)
		else:
			# Anillo apoyado debajo del item (en el piso o donde esté).
			var item := _target as Item
			var pos := item.global_position
			_cursor.global_position = Vector3(pos.x, maxf(pos.y - item.half_height, 0.0) + 0.02, pos.z)


func _interact() -> void:
	if held_item != null and not is_instance_valid(held_item):
		held_item = null
	if _target is Station and (_target as Station).on_fire:
		return  # no se puede usar nada que esté prendido fuego

	if held_item == null:
		if _target is Station:
			var item := (_target as Station).take_item(self)
			if item != null:
				_hold(item)
		elif _target is Item:
			_hold(_target as Item)
		return

	if _target is Station:
		if (_target as Station).receive_item(held_item):
			held_item = null
		return

	# Item suelto en el piso: intentar combinarlo; si no se puede, soltar.
	var result := Combine.Result.NONE
	if _target is Item:
		result = Combine.apply(_target as Item, held_item)
	match result:
		Combine.Result.HELD_CONSUMED:
			held_item = null
		Combine.Result.NONE:
			_drop()


func _hold(item: Item) -> void:
	held_item = item
	item.attach_to(_hand, Vector3.ZERO)
	_animator.pulse("grab")


func _drop() -> void:
	held_item.detach_to_world(items_root, _hand.global_position)
	held_item = null
	_animator.pulse("grab")


func is_dashing() -> bool:
	return _dash_timer > 0.0


func _throw() -> void:
	var forward := -global_transform.basis.z
	held_item.detach_to_world(items_root, _hand.global_position,
			forward * THROW_SPEED + Vector3.UP * THROW_UP)
	held_item = null
	PlayerSlots.rumble(slot, 0.25, 0.0, 0.06)
	_animator.pulse("throw")


# --- Caídas ----------------------------------------------------------------------

func _fall() -> void:
	if held_item != null and is_instance_valid(held_item):
		_drop()  # el item sigue cayendo solo (y se pierde, o vuelve si es plato)
	held_item = null
	visible = false
	velocity = Vector3.ZERO
	_respawn_timer = RESPAWN_TIME
	PlayerSlots.rumble(slot, 0.3, 0.7, 0.35)


func _respawn() -> void:
	global_position = spawn_point + Vector3(0, 0.3, 0)
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	visible = true


# --- Greybox ---------------------------------------------------------------------

func _build_body() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.1
	collision.shape = capsule
	collision.position.y = 0.55
	add_child(collision)

	# Aspecto elegido en el lobby (la colisión es la misma para todos).
	var model := ChefModel.create(style, color)
	add_child(model)
	_animator = ChefAnimator.new()
	_animator.model = model
	_animator.chef = self
	add_child(_animator)


func _build_hand_and_reach() -> void:
	_hand = Node3D.new()
	_hand.position = HAND_POS
	add_child(_hand)

	_reach = Area3D.new()
	_reach.collision_layer = 0
	_reach.collision_mask = 1 | 4   # estaciones e items
	_reach.monitorable = false
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = REACH_RADIUS
	cylinder.height = REACH_HEIGHT
	shape.shape = cylinder
	shape.position = REACH_POS
	_reach.add_child(shape)
	add_child(_reach)


func _build_cursor() -> void:
	_cursor = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.3
	torus.outer_radius = 0.38
	_cursor.mesh = torus
	var mat := Item.make_mat(color)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cursor.material_override = mat
	_cursor.top_level = true
	_cursor.visible = false
	add_child(_cursor)

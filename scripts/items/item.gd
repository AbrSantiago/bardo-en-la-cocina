class_name Item
extends RigidBody3D
## Base de todo lo que se agarra: ingredientes, platos (y a futuro ollas, sartenes, matafuegos...).
##
## Un item está en uno de tres estados:
##   - suelto en el mundo: física activa (holder == null)
##   - en la mano de un chef: hijo de su "mano", sin física
##   - apoyado en una estación: hijo de la estación, sin física

const LAYER_ITEMS := 4        # capa 3 ("items")
const MASK_ITEMS := 1 | 4     # chocan con el mundo y entre sí, no con los jugadores
const FALL_LIMIT := -8.0

var holder: Node3D = null
var half_height := 0.15       ## Distancia del centro a la base (para apoyarlo sobre superficies).
var thrown := false
var home: Station = null      ## Estación donde reaparece si se cae (ollas, sartenes, matafuego).

var _fell := false


func _ready() -> void:
	add_to_group("items")
	mass = 0.4
	lock_rotation = true
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	linear_damp = 0.5
	body_entered.connect(_on_body_entered)
	_build_visual()
	var collision := CollisionShape3D.new()
	collision.shape = _make_shape()
	add_child(collision)
	_set_physics_enabled(holder == null)


func _physics_process(_delta: float) -> void:
	if holder == null and not _fell and global_position.y < FALL_LIMIT:
		_fell = true
		_on_fell()


## Lo pone en la mano de un chef o sobre una estación.
func attach_to(new_parent: Node3D, local_pos: Vector3) -> void:
	holder = new_parent
	thrown = false
	if is_inside_tree():
		_set_physics_enabled(false)
		reparent(new_parent, false)
	else:
		new_parent.add_child(self)  # _ready() desactiva la física porque holder != null
	position = local_pos
	rotation = Vector3.ZERO
	reset_physics_interpolation()  # es un "teletransporte": no interpolar desde la posición vieja


## Lo suelta en el mundo, opcionalmente con velocidad (tirarlo).
func detach_to_world(world: Node3D, global_pos: Vector3, velocity: Vector3 = Vector3.ZERO) -> void:
	holder = null
	reparent(world, false)
	global_position = global_pos
	rotation = Vector3.ZERO
	reset_physics_interpolation()
	_set_physics_enabled(true)
	linear_velocity = velocity
	thrown = velocity.length() > 0.5


static func make_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	return mat


# --- Para sobreescribir ----------------------------------------------------------

func _build_visual() -> void:
	pass


func _make_shape() -> Shape3D:
	var shape := SphereShape3D.new()
	shape.radius = half_height
	return shape


func _on_fell() -> void:
	queue_free()


# --- Internos --------------------------------------------------------------------

func _set_physics_enabled(on: bool) -> void:
	freeze = not on
	collision_layer = LAYER_ITEMS if on else 0
	collision_mask = MASK_ITEMS if on else 0
	if not on:
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO


## Si lo tiraron y pega contra una estación, intenta quedar apoyado ahí
## (o meterse en el plato / la olla que haya), como en Overcooked.
func _on_body_entered(body: Node) -> void:
	if not thrown:
		return
	thrown = false
	if not multiplayer.is_server():
		return
	if body is Station:
		_land_on.call_deferred(body)


func _land_on(station: Station) -> void:
	if holder != null or not is_instance_valid(station) or station.on_fire:
		return
	station.validate()
	if station.placed_item == null:
		if station.accepts(self):
			station.place(self)
	else:
		Combine.apply(station.placed_item, self)

class_name ModelLib
extends RefCounted
## Acceso a los modelos 3D (KayKit Restaurant Bits, CC0) ya ajustados a la escala
## del juego: KayKit usa celdas de 2 m y el juego de 1 m, así que todo va a 0,5.
##
## Si un modelo no existe (o Godot todavía no lo importó), instance() devuelve
## null y quien lo pidió usa su versión greybox. Así el juego nunca se rompe por
## un asset faltante.

const ROOT := "res://assets/kaykit/restaurant_bits/"
const KAYKIT_SCALE := 0.5

static var _cache := {}


## Instancia un modelo por nombre (sin extensión), escalado a la grilla del juego.
## extra_scale multiplica sobre la escala base (ej. 0.8 para achicar un ingrediente).
static func instance(model_name: String, extra_scale: float = 1.0) -> Node3D:
	var scene := _load(model_name)
	if scene == null:
		return null
	var node := scene.instantiate() as Node3D
	if node == null:
		return null
	node.scale = Vector3.ONE * KAYKIT_SCALE * extra_scale
	Toon.apply(node)
	return node


## Como instance(), pero centrado en X/Z y con la base en y = 0 (según su caja).
## Útil para modelos con el origen corrido (ej. lechuga picada).
static func instance_centered(model_name: String, extra_scale: float = 1.0) -> Node3D:
	var model := instance(model_name, extra_scale)
	if model == null:
		return null
	var holder := Node3D.new()
	holder.add_child(model)
	var box := local_aabb(holder)
	model.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return holder


static func exists(model_name: String) -> bool:
	return _load(model_name) != null


## Caja que ocupan todas las mallas de `node`, en el espacio de `node`
## (funciona aunque el nodo todavía no esté en el árbol).
static func local_aabb(node: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for entry in _collect_meshes(node, Transform3D.IDENTITY):
		var mesh_instance: MeshInstance3D = entry[0]
		var xform: Transform3D = entry[1]
		if mesh_instance.mesh == null:
			continue
		var box := xform * mesh_instance.mesh.get_aabb()
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result


static func _collect_meshes(node: Node, parent_xform: Transform3D) -> Array:
	var found := []
	for child in node.get_children():
		var xform := parent_xform
		if child is Node3D:
			xform = parent_xform * (child as Node3D).transform
		if child is MeshInstance3D:
			found.append([child, xform])
		found.append_array(_collect_meshes(child, xform))
	return found


static func _load(model_name: String) -> PackedScene:
	if _cache.has(model_name):
		return _cache[model_name]
	var path := ROOT + model_name + ".gltf"
	var scene: PackedScene = null
	if ResourceLoader.exists(path):
		scene = load(path) as PackedScene
	_cache[model_name] = scene
	return scene

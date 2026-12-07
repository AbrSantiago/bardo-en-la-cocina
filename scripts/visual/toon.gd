class_name Toon
extends RefCounted
## Sombreado "toon" (luz en escalones, como dibujo animado) para todo lo 3D.
## Los materiales de los modelos importados (KayKit) se duplican UNA vez con
## el modo toon y se reutilizan; los de las primitivas los arma Item.make_mat().

static var _converted := {}   # material original -> versión toon


## Configura un StandardMaterial3D para el look toon.
static func setup(mat: BaseMaterial3D) -> void:
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.roughness = 1.0


## Pasa a toon todos los materiales de las mallas dentro de `node`.
static func apply(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			_convert_mesh(child as MeshInstance3D)
		apply(child)


static func _convert_mesh(instance: MeshInstance3D) -> void:
	if instance.mesh == null:
		return
	for i in instance.mesh.get_surface_count():
		var original := instance.get_active_material(i)
		if not (original is BaseMaterial3D):
			continue
		if not _converted.has(original):
			var toon := (original as BaseMaterial3D).duplicate() as BaseMaterial3D
			setup(toon)
			_converted[original] = toon
		instance.set_surface_override_material(i, _converted[original])

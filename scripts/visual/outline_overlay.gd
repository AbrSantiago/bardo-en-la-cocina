class_name OutlineOverlay
extends MeshInstance3D
## Quad a pantalla completa con el shader de contornos (outline.gdshader).
## Se agrega como hijo de la cámara del nivel. Se prende/apaga desde Opciones.

const SHADER := preload("res://scripts/visual/outline.gdshader")


func _ready() -> void:
	add_to_group("outline_overlay")
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Que nunca lo descarte el frustum culling (el vertex shader lo pega a la pantalla).
	extra_cull_margin = 16384.0
	custom_aabb = AABB(Vector3(-10000, -10000, -10000), Vector3(20000, 20000, 20000))
	visible = Settings.outlines

class_name Stove
extends Station
## Hornalla: solo acepta ollas y sartenes, y las cocina mientras estén arriba.
## Si lo de arriba se quema, la hornalla se prende fuego.


func _init() -> void:
	body_color = Color(0.36, 0.36, 0.4)


func accepts(item: Item) -> bool:
	return item is CookingVessel


func _station_tick(delta: float) -> void:
	if not multiplayer.is_server() or on_fire:
		return
	validate()
	if placed_item is CookingVessel:
		if (placed_item as CookingVessel).heat(delta):
			ignite()


func _model_name() -> String:
	return "stove_single"


func _build_extra() -> void:
	if has_model:
		top_height = 0.6   # las hornallas de KayKit son más altas que las mesadas
		return
	var burner := MeshInstance3D.new()
	var burner_mesh := CylinderMesh.new()
	burner_mesh.top_radius = 0.32
	burner_mesh.bottom_radius = 0.32
	burner_mesh.height = 0.02
	burner.mesh = burner_mesh
	burner.position.y = SIZE.y + 0.01
	burner.material_override = Item.make_mat(Color(0.12, 0.12, 0.13))
	add_child(burner)
	_add_front_label("HORNALLA")

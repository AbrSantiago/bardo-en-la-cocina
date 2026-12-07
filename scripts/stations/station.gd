class_name Station
extends StaticBody3D
## Base de todo lo que ocupa una celda de la cocina y puede tener un item arriba:
## mesadas, cajones, tabla de picar, tacho, entrega...
##
## El greybox se arma en código. Cuando haya modelos (KayKit), se reemplaza
## _build_body() por instanciar el modelo correspondiente.

const SIZE := Vector3(0.98, 0.9, 0.98)

var placed_item: Item = null
var body_color := Color(0.62, 0.58, 0.52)


func _ready() -> void:
	add_to_group("stations")
	collision_layer = 1
	collision_mask = 0
	_build_body()
	_build_extra()


## ¿Puede quedar apoyado este item acá? (para soltar y para items tirados)
func accepts(_item: Item) -> bool:
	return true


## Un chef con las manos vacías interactúa. Devuelve el item que pasa a sostener, o null.
func take_item(_by: Node) -> Item:
	validate()
	if placed_item == null:
		return null
	var item := placed_item
	placed_item = null
	return item


## Un chef que sostiene `item` interactúa.
## Devuelve true si el chef se queda con las manos vacías.
func receive_item(item: Item) -> bool:
	validate()
	if placed_item == null:
		if not accepts(item):
			return false
		place(item)
		return true
	# Combinaciones: ingrediente sobre plato apoyado / plato en mano sobre ingrediente apoyado
	if placed_item is Plate and item is Ingredient:
		return (placed_item as Plate).add_ingredient(item as Ingredient)
	if placed_item is Ingredient and item is Plate:
		if (item as Plate).add_ingredient(placed_item as Ingredient):
			placed_item = null
		return false
	return false


func place(item: Item) -> void:
	placed_item = item
	item.attach_to(self, Vector3(0, SIZE.y + item.half_height, 0))


## Limpia la referencia si el item apoyado ya no existe.
func validate() -> void:
	if placed_item != null and (not is_instance_valid(placed_item) or placed_item.is_queued_for_deletion()):
		placed_item = null


func get_top_global() -> Vector3:
	return global_position + Vector3(0, SIZE.y, 0)


# --- Construcción del greybox ---------------------------------------------------

func _build_body() -> void:
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SIZE
	collision.shape = box
	collision.position.y = SIZE.y / 2.0
	add_child(collision)

	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = SIZE
	mesh.mesh = box_mesh
	mesh.position.y = SIZE.y / 2.0
	mesh.material_override = Item.make_mat(body_color)
	add_child(mesh)


## Para que cada estación agregue sus detalles visuales.
func _build_extra() -> void:
	pass


## Cartel en la cara que mira a la cámara (+Z).
func _add_front_label(text: String, color: Color = Color.WHITE) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 56
	label.pixel_size = 0.004
	label.outline_size = 12
	label.modulate = color
	label.position = Vector3(0, SIZE.y * 0.55, SIZE.z / 2.0 + 0.01)
	add_child(label)
	return label

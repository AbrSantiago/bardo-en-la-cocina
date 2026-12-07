class_name Crate
extends Station
## Cajón de ingredientes: con las manos vacías te da uno nuevo (infinitos).
## Si hay algo apoyado arriba, se comporta como mesada.

var ingredient_id := "tomate"


func _init() -> void:
	body_color = Color(0.58, 0.40, 0.24)


func take_item(by: Node) -> Item:
	validate()
	if on_fire:
		return null
	if placed_item != null:
		return super(by)
	return Ingredient.create(ingredient_id)


const CRATE_MODELS := {
	"tomate": "crate_tomatoes", "lechuga": "crate_lettuce", "cebolla": "crate_onions",
	"carne": "crate_steak", "pan": "crate_buns",
}


func _model_name() -> String:
	return CRATE_MODELS.get(ingredient_id, "crate")


func _build_extra() -> void:
	if has_model:
		return
	var band := MeshInstance3D.new()
	var band_mesh := BoxMesh.new()
	band_mesh.size = Vector3(SIZE.x * 0.8, 0.14, 0.04)
	band.mesh = band_mesh
	band.position = Vector3(0, SIZE.y * 0.82, SIZE.z / 2.0)
	band.material_override = Item.make_mat(Ingredients.color_of(ingredient_id))
	add_child(band)
	_add_front_label(Ingredients.raw_name(ingredient_id))  # Label3D se traduce solo

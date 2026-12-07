class_name TrashBin
extends Station
## Tacho: tira ingredientes; si le acercás un plato, una olla o una sartén, la vacía.


func _init() -> void:
	body_color = Color(0.28, 0.28, 0.30)


func accepts(_item: Item) -> bool:
	return false


func receive_item(item: Item) -> bool:
	if on_fire:
		return false
	if item is Ingredient:
		item.queue_free()
		return true
	if item is Plate:
		(item as Plate).clear_contents()
	elif item is CookingVessel:
		(item as CookingVessel).empty_contents()
	return false


func _build_extra() -> void:
	_add_front_label("TACHO")

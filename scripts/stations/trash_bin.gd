class_name TrashBin
extends Station
## Tacho: tira ingredientes; si le acercás un plato, lo vacía.


func _init() -> void:
	body_color = Color(0.28, 0.28, 0.30)


func accepts(_item: Item) -> bool:
	return false


func receive_item(item: Item) -> bool:
	if item is Ingredient:
		item.queue_free()
		return true
	if item is Plate:
		(item as Plate).clear_contents()
	return false


func _build_extra() -> void:
	_add_front_label("TACHO")

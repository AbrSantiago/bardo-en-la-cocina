class_name DeliveryWindow
extends Station
## Ventanilla de entrega: recibe platos. Si coinciden con un pedido suman puntos;
## si no, el plato se va igual (como en Overcooked). El plato vuelve por la
## devolución de platos al rato.


func _init() -> void:
	body_color = Color(0.30, 0.55, 0.35)


func accepts(_item: Item) -> bool:
	return false


func receive_item(item: Item) -> bool:
	if on_fire or not (item is Plate):
		return false
	var plate := item as Plate
	var order_manager := get_tree().get_first_node_in_group("order_manager") as OrderManager
	if order_manager != null:
		order_manager.try_deliver(plate.contents)
	plate.queue_free()
	PlateReturn.request_plate(get_tree())
	return true


func _build_extra() -> void:
	_add_front_label("ENTREGA")

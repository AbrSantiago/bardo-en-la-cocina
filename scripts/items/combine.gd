class_name Combine
extends RefCounted
## Reglas de "juntar" dos items: el que está apoyado (target, en una estación o
## en el piso) y el que tiene el chef en la mano (held).
##
## Un solo lugar para todas las combinaciones, así estaciones, chef e items
## tirados se comportan igual.

enum Result {
	NONE,             ## No se combinaron.
	HELD_CONSUMED,    ## El de la mano se consumió (el chef queda con las manos vacías).
	TARGET_CONSUMED,  ## El apoyado se consumió (la estación queda vacía).
	CHANGED,          ## Se pasó contenido de uno a otro; los dos siguen existiendo.
}


static func apply(target: Item, held: Item) -> Result:
	if not is_instance_valid(target) or not is_instance_valid(held):
		return Result.NONE

	# Ingrediente -> plato
	if target is Plate and held is Ingredient:
		return _consumed((target as Plate).add_ingredient(held as Ingredient), Result.HELD_CONSUMED)
	if held is Plate and target is Ingredient:
		return _consumed((held as Plate).add_ingredient(target as Ingredient), Result.TARGET_CONSUMED)

	# Ingrediente -> olla / sartén
	if target is CookingVessel and held is Ingredient:
		return _consumed((target as CookingVessel).add_ingredient(held as Ingredient), Result.HELD_CONSUMED)
	if held is CookingVessel and target is Ingredient:
		return _consumed((held as CookingVessel).add_ingredient(target as Ingredient), Result.TARGET_CONSUMED)

	# Servir: olla / sartén -> plato
	if target is CookingVessel and held is Plate:
		return _consumed((held as Plate).take_from_vessel(target as CookingVessel), Result.CHANGED)
	if held is CookingVessel and target is Plate:
		return _consumed((target as Plate).take_from_vessel(held as CookingVessel), Result.CHANGED)

	return Result.NONE


static func _consumed(ok: bool, result: Result) -> Result:
	return result if ok else Result.NONE

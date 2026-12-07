class_name Ingredients
extends RefCounted
## Catálogo de ingredientes.
##
## Flags:
##   picable   se pica en la tabla
##   olla      picado, va a la olla (sopas)
##   plancha   picado, va a la sartén; no se puede emplatar sin cocinar
##   fem       para el texto ("picada" vs "picado")
##
## Claves de contenido (lo que guardan platos y recetas):
##   "tomate:picado"              ingrediente picado
##   "pan:crudo"                  ingrediente tal cual sale del cajón
##   "carne:cocido"               salido de la sartén
##   "sopa:cebolla+tomate+tomate" salido de la olla (ids ordenados)
##
## Por ahora es data en código para iterar rápido. Cuando haya modelos reales
## conviene pasarlo a Resources (.tres) editables desde el inspector.

const DATA := {
	"tomate": {
		"nombre": "Tomate", "color": Color(0.88, 0.18, 0.14),
		"picable": true, "olla": true,
		"modelo": "food_ingredient_tomato", "modelo_picado": "food_ingredient_tomato_slices",
	},
	"lechuga": {
		"nombre": "Lechuga", "color": Color(0.38, 0.78, 0.28),
		"picable": true, "fem": true,
		"modelo": "food_ingredient_lettuce", "modelo_picado": "food_ingredient_lettuce_chopped",
	},
	"cebolla": {
		"nombre": "Cebolla", "color": Color(0.86, 0.72, 0.88),
		"picable": true, "olla": true, "fem": true,
		"modelo": "food_ingredient_onion", "modelo_picado": "food_ingredient_onion_chopped",
	},
	"carne": {
		"nombre": "Carne", "color": Color(0.82, 0.32, 0.36),
		"color_cocido": Color(0.45, 0.26, 0.14),
		"picable": true, "plancha": true, "fem": true,
		"modelo": "food_ingredient_steak", "modelo_picado": "food_ingredient_steak_pieces",
		"modelo_cocido": "food_ingredient_burger_cooked",
		"modelo_crudo_sarten": "food_ingredient_burger_uncooked",
		"modelo_quemado": "food_ingredient_burger_trash",
	},
	"pan": {
		"nombre": "Pan", "color": Color(0.92, 0.72, 0.42),
		"modelo": "food_ingredient_bun",
	},
}


## Nombre en el idioma actual.
static func display_name(id: String) -> String:
	return I18n.t(raw_name(id))


## Nombre en castellano (clave de traducción; para textos que se traducen solos).
static func raw_name(id: String) -> String:
	if DATA.has(id):
		return DATA[id]["nombre"]
	return id


static func color_of(id: String) -> Color:
	if DATA.has(id):
		return DATA[id]["color"]
	return Color.MAGENTA


static func cooked_color_of(id: String) -> Color:
	if DATA.has(id) and DATA[id].has("color_cocido"):
		return DATA[id]["color_cocido"]
	return color_of(id).darkened(0.35)


static func is_choppable(id: String) -> bool:
	return _flag(id, "picable")


static func goes_in_pot(id: String) -> bool:
	return _flag(id, "olla")


static func goes_on_pan(id: String) -> bool:
	return _flag(id, "plancha")


## Color promedio de una sopa hecha con estos ingredientes.
static func soup_color(ids: Array) -> Color:
	if ids.is_empty():
		return Color(0.5, 0.4, 0.3)
	var sum := Color(0, 0, 0)
	for id: String in ids:
		sum += color_of(id)
	return Color(sum.r / ids.size(), sum.g / ids.size(), sum.b / ids.size()).darkened(0.1)


## Color con el que se dibuja una clave de contenido en el plato.
static func color_of_key(key: String) -> Color:
	var parts := key.split(":")
	if parts[0] == "sopa":
		return soup_color(Array(parts[1].split("+")))
	if parts.size() > 1 and parts[1] == "cocido":
		return cooked_color_of(parts[0])
	return color_of(parts[0]).lightened(0.15)


## Texto legible de una clave de contenido.
static func describe_key(key: String) -> String:
	var parts := key.split(":")
	if parts[0] == "sopa":
		var ids := parts[1].split("+")
		var first := ids[0]
		var all_same := true
		for id in ids:
			if id != first:
				all_same = false
		if all_same:
			return I18n.t("Olla con %d× %s") % [ids.size(), display_name(first)]
		var names: PackedStringArray = []
		for id in ids:
			names.append(display_name(id))
		return I18n.t("Olla con %s") % ", ".join(names)

	var name := display_name(parts[0])
	if parts.size() > 1:
		match parts[1]:
			"picado":
				return I18n.t("%s picada" if _flag(parts[0], "fem") else "%s picado") % name
			"cocido":
				return I18n.t("%s a la plancha") % name
	return name


static func _flag(id: String, flag: String) -> bool:
	if not DATA.has(id):
		return false
	return DATA[id].get(flag, false)


## Nombre del modelo 3D para un ingrediente en un estado
## ("modelo", "modelo_picado", "modelo_cocido", ...). "" si no tiene.
static func model_for(id: String, key: String = "modelo") -> String:
	if not DATA.has(id):
		return ""
	return DATA[id].get(key, DATA[id].get("modelo", ""))


## Modelo para una clave de contenido de plato ("tomate:picado", "carne:cocido"...).
static func model_for_key(key: String) -> String:
	var parts := key.split(":")
	if parts.size() < 2:
		return model_for(parts[0])
	match parts[1]:
		"picado":
			return model_for(parts[0], "modelo_picado")
		"cocido":
			return model_for(parts[0], "modelo_cocido")
	return model_for(parts[0])

class_name Recipes
extends RefCounted
## Catálogo de recetas. Cada ingrediente es una clave de contenido
## (ver Ingredients). El orden no importa.

const DATA := {
	"ensalada_tomate": {
		"nombre": "Ensalada de tomate",
		"ingredientes": ["tomate:picado"],
		"puntos": 20,
	},
	"ensalada_mixta": {
		"nombre": "Ensalada mixta",
		"ingredientes": ["lechuga:picado", "tomate:picado"],
		"puntos": 30,
	},
	"ensalada_completa": {
		"nombre": "Ensalada completa",
		"ingredientes": ["cebolla:picado", "lechuga:picado", "tomate:picado"],
		"puntos": 45,
	},
	"sopa_tomate": {
		"nombre": "Sopa de tomate",
		"ingredientes": ["sopa:tomate+tomate+tomate"],
		"puntos": 40,
	},
	"sopa_cebolla": {
		"nombre": "Sopa de cebolla",
		"ingredientes": ["sopa:cebolla+cebolla+cebolla"],
		"puntos": 40,
	},
	"hamburguesa": {
		"nombre": "Hamburguesa",
		"ingredientes": ["carne:cocido", "pan:crudo"],
		"puntos": 40,
	},
	"hamburguesa_completa": {
		"nombre": "Hamburguesa completa",
		"ingredientes": ["carne:cocido", "lechuga:picado", "pan:crudo"],
		"puntos": 55,
	},
}


## Nombre en el idioma actual.
static func display_name(recipe_id: String) -> String:
	if DATA.has(recipe_id):
		return I18n.t(DATA[recipe_id]["nombre"])
	return recipe_id


static func points(recipe_id: String) -> int:
	if DATA.has(recipe_id):
		return DATA[recipe_id]["puntos"]
	return 0


static func ingredients_text(recipe_id: String) -> String:
	if not DATA.has(recipe_id):
		return ""
	var names: PackedStringArray = []
	for key: String in DATA[recipe_id]["ingredientes"]:
		names.append(Ingredients.describe_key(key))
	return " + ".join(names)


## ¿El contenido de un plato coincide con la receta? (sin importar el orden)
static func matches(recipe_id: String, contents: Array) -> bool:
	if not DATA.has(recipe_id):
		return false
	var wanted: Array = (DATA[recipe_id]["ingredientes"] as Array).duplicate()
	var got: Array = contents.duplicate()
	if wanted.size() != got.size():
		return false
	wanted.sort()
	got.sort()
	for i in wanted.size():
		if str(wanted[i]) != str(got[i]):
			return false
	return true

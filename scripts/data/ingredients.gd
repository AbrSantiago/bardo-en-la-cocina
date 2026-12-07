class_name Ingredients
extends RefCounted
## Catálogo de ingredientes.
##
## Por ahora es data en código para iterar rápido. Cuando haya modelos reales
## conviene pasarlo a Resources (.tres) editables desde el inspector.

const DATA := {
	"tomate": {"nombre": "Tomate", "color": Color(0.88, 0.18, 0.14), "picable": true},
	"lechuga": {"nombre": "Lechuga", "color": Color(0.38, 0.78, 0.28), "picable": true},
	"cebolla": {"nombre": "Cebolla", "color": Color(0.86, 0.72, 0.88), "picable": true},
}


static func display_name(id: String) -> String:
	if DATA.has(id):
		return DATA[id]["nombre"]
	return id


static func color_of(id: String) -> Color:
	if DATA.has(id):
		return DATA[id]["color"]
	return Color.MAGENTA


static func is_choppable(id: String) -> bool:
	if DATA.has(id):
		return DATA[id]["picable"]
	return false


## "tomate:picado" -> "Tomate picado"
static func describe_key(key: String) -> String:
	var parts := key.split(":")
	var text := display_name(parts[0])
	if parts.size() > 1 and parts[1] == "picado":
		text += " picado"
	return text

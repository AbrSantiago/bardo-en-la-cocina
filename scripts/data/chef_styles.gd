class_name ChefStyles
extends RefCounted
## Cocineros elegibles en el lobby y paleta de colores.
##
## Por ahora son variantes greybox (proporciones, gorro, bigote). Cuando haya
## modelos reales, cada estilo apunta a su escena y ChefModel la instancia.
## La colisión es igual para todos: elegir cocinero no cambia cómo se juega.

const STYLES := [
	{"id": "clasico", "nombre": "Clásico", "height": 1.1, "radius": 0.32, "hat": "toque"},
	{"id": "petiso", "nombre": "Petiso", "height": 0.8, "radius": 0.36, "hat": "toque"},
	{"id": "bigotudo", "nombre": "Bigotudo", "height": 1.1, "radius": 0.32, "hat": "toque", "mustache": true},
	{"id": "gorra", "nombre": "De gorra", "height": 1.0, "radius": 0.3, "hat": "cap"},
	{"id": "pelado", "nombre": "Pelado", "height": 1.05, "radius": 0.34, "hat": "none", "mustache": true},
	{"id": "vincha", "nombre": "Deportista", "height": 1.15, "radius": 0.3, "hat": "headband"},
]

## Colores de jugador (nombre en castellano; se traduce al mostrarse).
const COLORS := [
	{"nombre": "Rojo", "color": Color(0.92, 0.33, 0.30)},
	{"nombre": "Azul", "color": Color(0.30, 0.55, 0.95)},
	{"nombre": "Amarillo", "color": Color(0.95, 0.78, 0.22)},
	{"nombre": "Verde", "color": Color(0.45, 0.82, 0.38)},
	{"nombre": "Violeta", "color": Color(0.62, 0.42, 0.88)},
	{"nombre": "Naranja", "color": Color(0.98, 0.58, 0.22)},
	{"nombre": "Celeste", "color": Color(0.45, 0.78, 0.95)},
	{"nombre": "Rosa", "color": Color(0.95, 0.52, 0.72)},
]


static func style_count() -> int:
	return STYLES.size()


static func color_count() -> int:
	return COLORS.size()


static func style(index: int) -> Dictionary:
	return STYLES[wrapi(index, 0, STYLES.size())]


static func color(index: int) -> Color:
	return COLORS[wrapi(index, 0, COLORS.size())]["color"]


static func color_name(index: int) -> String:
	return COLORS[wrapi(index, 0, COLORS.size())]["nombre"]

class_name LevelData
extends Resource
## Definición de un nivel: layout en texto, duración, recetas y umbrales de estrellas.
##
## Leyenda del layout (una letra = una celda de 1x1 m):
##   .  piso                       (espacio)  vacío: el que pisa ahí se cae
##   S  piso + punto de aparición  C  mesada
##   P  mesada con un plato        F  mesada con matafuego
##   K  tabla de picar             X  tacho de basura
##   H  hornalla con olla          J  hornalla con sartén
##   E  ventanilla de entrega      R  devolución de platos
##   Cajones: T tomate · L lechuga · O cebolla · M carne · B pan

@export var level_id := "1-1"
@export var display_name := "Nivel sin nombre"
@export_multiline var layout := ""
@export var duration_sec := 180.0
@export var recipe_ids := PackedStringArray()
## Puntaje mínimo para 1, 2, 3 y 4 estrellas.
@export var star_thresholds := PackedInt32Array([40, 80, 120, 160])
@export var order_interval_sec := 14.0
@export var order_time_limit_sec := 60.0
@export var max_orders := 4


func stars_for(score: int) -> int:
	var stars := 0
	for threshold in star_thresholds:
		if score >= threshold:
			stars += 1
	return stars

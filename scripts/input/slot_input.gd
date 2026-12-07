class_name SlotInput
extends RefCounted
## Estado de input de UN jugador durante el frame de física actual.
##
## Hoy lo llena PlayerSlots leyendo teclado/joystick local. Cuando sumemos online,
## un SlotInput también va a poder llenarse con lo que manda un cliente por red:
## el resto del juego no se entera de dónde viene.

var move := Vector2.ZERO       ## Dirección de movimiento (x = derecha, y = abajo en pantalla).
var grab_pressed := false      ## Agarrar / soltar (solo el frame en que se apretó).
var action_pressed := false    ## Acción: tirar (solo el frame en que se apretó).
var action_held := false       ## Acción mantenida: picar.
var dash_pressed := false      ## Dash (solo el frame en que se apretó).


func reset() -> void:
	move = Vector2.ZERO
	grab_pressed = false
	action_pressed = false
	action_held = false
	dash_pressed = false

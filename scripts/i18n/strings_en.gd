class_name StringsEn
extends RefCounted
## Traducciones al inglés. Clave = texto en castellano tal cual aparece en el código.
## Los "%d" / "%s" tienen que mantenerse (en el orden que necesite cada idioma).
## Verificar que no falte nada: python tools/check_translations.py

const MESSAGES := {
	# --- Menú principal ---
	"Elegí un nivel": "Choose a level",
	"Jugadores (%d/4): %s": "Players (%d/4): %s",
	"Récord: %d": "Best: %d",
	"Sin jugar": "Not played yet",
	"Controles": "Controls",
	"Opciones": "Options",
	"Salir del juego": "Quit game",
	"Para sumarte: %s (teclado izq.) · %s (teclado der.) · %s (joystick)":
		"To join: %s (left keyboard) · %s (right keyboard) · %s (gamepad)",

	# --- Pausa y resultados ---
	"Pausa": "Paused",
	"Continuar": "Resume",
	"Reiniciar": "Restart",
	"Reintentar": "Retry",
	"Siguiente nivel": "Next level",
	"Elegir nivel": "Level select",
	"¡Terminó el turno!": "Shift's over!",
	"%d puntos": "%d points",
	"¡RÉCORD!": "NEW RECORD!",
	"Entregados: %d   Perdidos: %d": "Delivered: %d   Missed: %d",

	# --- HUD ---
	"Puntos: %d": "Score: %d",
	"Pausa: Esc · Menu / Options": "Pause: Esc · Menu / Options",

	# --- Dispositivos ---
	"Teclado izq.": "Left keyboard",
	"Teclado der.": "Right keyboard",
	"Joystick": "Gamepad",
	"Joystick %d": "Gamepad %d",
	"Joystick %d (%s)": "Gamepad %d (%s)",
	"%s izq.": "Left %s",
	"%s der.": "Right %s",

	# --- Controles ---
	"Moverse": "Move",
	"Flechas": "Arrow keys",
	"Stick izq. / cruceta": "Left stick / D-pad",
	"Stick / cruceta": "Stick / D-pad",
	"Sumarse · agarrar · soltar": "Join · grab · drop",
	"Tirar · picar · matafuego": "Throw · chop · extinguisher",
	"Menús: elegir": "Menus: select",
	"Menús: volver": "Menus: back",
	"Enter / Espacio": "Enter / Space",
	"Cruz": "Cross",
	"Círculo": "Circle",
	"Cuadrado": "Square",
	"Triángulo": "Triangle",
	"Cualquier dispositivo libre se suma apretando \"agarrar\" (menú o partida). Se reasignan en Opciones.":
		"Any free device joins by pressing \"grab\" (in a menu or mid-game). Rebind them in Options.",

	# --- Reasignar controles ---
	"Reasignar controles": "Rebind controls",
	"Elegí una casilla y apretá la tecla o el botón nuevo. Si ya estaba en uso, se intercambian.":
		"Pick a slot and press the new key or button. If it was already in use, the two are swapped.",
	"Arriba": "Up",
	"Abajo": "Down",
	"Izquierda": "Left",
	"Derecha": "Right",
	"Agarrar / soltar": "Grab / drop",
	"Tirar / picar / matafuego": "Throw / chop / extinguisher",
	"Apretá una tecla…": "Press a key…",
	"Apretá un botón…": "Press a button…",
	"Restablecer": "Reset to defaults",
	"Volver": "Back",

	# --- Opciones ---
	"Idioma": "Language",
	"Modo de ventana": "Window mode",
	"Ventana": "Windowed",
	"Sin bordes": "Borderless",
	"Pantalla completa": "Fullscreen",
	"Resolución": "Resolution",
	"Resolución (solo en ventana)": "Resolution (windowed only)",
	"Activada": "On",
	"Desactivada": "Off",
	"Desactivado": "Off",
	"Adaptativa": "Adaptive",
	"Tope de FPS": "FPS limit",
	"Sin límite": "Unlimited",
	"Mostrar FPS": "Show FPS",
	"Sí": "Yes",
	"Escala de render 3D": "3D render scale",
	"Sombras": "Shadows",
	"Contornos": "Outlines",
	"Oclusión ambiental (SSAO)": "Ambient occlusion (SSAO)",
	"Con VSync activada, el juego va a los Hz de tu monitor y el tope de FPS solo sirve si es más bajo.":
		"With VSync on, the game runs at your monitor's refresh rate and the FPS limit only matters if it's lower.",
	"Volumen general": "Master volume",
	"Accesibilidad": "Accessibility",
	"Vibración": "Vibration",
	"Tamaño de la interfaz": "Interface size",

	# --- Cocina: estaciones ---
	"PICAR": "CHOP",
	"ENTREGA": "SERVE",
	"PLATOS": "PLATES",
	"TACHO": "TRASH",
	"HORNALLA": "STOVE",

	# --- Ingredientes ---
	"Tomate": "Tomato",
	"Lechuga": "Lettuce",
	"Cebolla": "Onion",
	"Carne": "Meat",
	"Pan": "Bun",
	"%s picado": "Chopped %s",
	"%s picada": "Chopped %s",
	"%s a la plancha": "Grilled %s",
	"Olla con %d× %s": "Pot with %d× %s",
	"Olla con %s": "Pot with %s",

	# --- Recetas ---
	"Ensalada de tomate": "Tomato salad",
	"Ensalada mixta": "Mixed salad",
	"Ensalada completa": "Garden salad",
	"Sopa de tomate": "Tomato soup",
	"Sopa de cebolla": "Onion soup",
	"Hamburguesa": "Burger",
	"Hamburguesa completa": "Deluxe burger",

	# --- Niveles ---
	"Ensaladas de prueba": "Salad warm-up",
	"Sopas y hamburguesas": "Soups and burgers",

	# --- Menú principal / lobby ---
	"Jugar": "Play",
	"Co-op caótico de cocina para 1 a 4 jugadores": "Chaotic co-op cooking for 1 to 4 players",
	"Cocineros": "Chefs",
	"Cada uno con su control: izquierda/derecha cambia el color, arriba/abajo el cocinero, agarrar = listo, dash = no listo.":
		"Everyone uses their own controller: left/right changes color, up/down changes chef, grab = ready, dash = not ready.",
	"Jugador %d": "Player %d",
	"Libre": "Free",
	"Apretá agarrar para sumarte": "Press grab to join",
	"Agarrar = listo": "Grab = ready",
	"¡LISTO!": "READY!",
	"Cocinero: %s": "Chef: %s",
	"Color: %s": "Color: %s",
	"Listos: %d/%d · se sigue cuando estén todos": "Ready: %d/%d · starts when everyone is ready",
	"¡A cocinar!": "Let's cook!",
	"Volver (Esc / Options)": "Back (Esc / Options)",
	"Cambiar cocineros": "Change chefs",

	# --- Cocineros y colores ---
	"Clásico": "Classic",
	"Petiso": "Shorty",
	"Bigotudo": "Mustache",
	"De gorra": "Cap",
	"Pelado": "Baldy",
	"Deportista": "Sporty",
	"Rojo": "Red",
	"Azul": "Blue",
	"Amarillo": "Yellow",
	"Verde": "Green",
	"Violeta": "Purple",
	"Naranja": "Orange",
	"Celeste": "Sky blue",
	"Rosa": "Pink",

	# --- Selección de niveles ---
	"Volver al lobby": "Back to lobby",
	"BLOQUEADO": "LOCKED",
	"Necesitás %d★ en «%s»": "You need %d★ in “%s”",
	"Conseguí 1★ en %s": "Get 1★ in %s",
	"La cocina del barrio": "The neighborhood kitchen",
	"Hora pico": "Rush hour",
	"Todo junto": "All together",
	"¡Nuevo nivel desbloqueado!": "New level unlocked!",

	# --- Combo de propinas ---
	"Propina x%d": "Tip x%d",
	"propina x%d": "tip x%d",
	"Mejor combo: x%d": "Best combo: x%d",
}

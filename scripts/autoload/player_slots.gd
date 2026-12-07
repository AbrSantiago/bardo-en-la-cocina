extends Node
## Autoload "PlayerSlots".
##
## Asigna dispositivos de entrada (teclado izquierdo, teclado derecho, joysticks)
## a slots de jugador 0..3 y expone un SlotInput por slot.
##
## Regla de oro: el gameplay NUNCA lee Input directo; lee PlayerSlots.get_input(slot).
## Así el mismo código sirve para co-op local, online o mixto.
##
## Para sumarse a la partida: apretar "agarrar" en un dispositivo libre.
##
## Menús y joysticks: Godot trae las acciones ui_* (ui_up, ui_accept...) con un
## mapeo de joystick propio que con algunos mandos (PS4, DS4Windows, Steam Input)
## no responde. Para que TODOS los mandos anden igual, acá se sacan los eventos de
## joystick de esas acciones y se "inyectan" a partir de la misma lectura directa
## que usa el gameplay. El teclado y el mouse siguen por el camino normal de Godot.

signal player_joined(slot: int)

const MAX_PLAYERS := 4
const STICK_DEADZONE := 0.25

const SLOT_COLORS := [
	Color(0.92, 0.33, 0.30),  # rojo
	Color(0.30, 0.55, 0.95),  # azul
	Color(0.95, 0.78, 0.22),  # amarillo
	Color(0.45, 0.82, 0.38),  # verde
]

## Teclas por posición física (layout US). Anda igual en teclado latinoamericano.
## Cada entrada: [keycode, ubicación] (para distinguir Shift/Ctrl izquierdo y derecho).
const KEYBOARD_LAYOUTS := {
	"kb1": {
		"up": [KEY_W, KEY_LOCATION_UNSPECIFIED],
		"down": [KEY_S, KEY_LOCATION_UNSPECIFIED],
		"left": [KEY_A, KEY_LOCATION_UNSPECIFIED],
		"right": [KEY_D, KEY_LOCATION_UNSPECIFIED],
		"grab": [KEY_SPACE, KEY_LOCATION_UNSPECIFIED],
		"action": [KEY_SHIFT, KEY_LOCATION_LEFT],
		"dash": [KEY_CTRL, KEY_LOCATION_LEFT],
	},
	"kb2": {
		"up": [KEY_UP, KEY_LOCATION_UNSPECIFIED],
		"down": [KEY_DOWN, KEY_LOCATION_UNSPECIFIED],
		"left": [KEY_LEFT, KEY_LOCATION_UNSPECIFIED],
		"right": [KEY_RIGHT, KEY_LOCATION_UNSPECIFIED],
		"grab": [KEY_CTRL, KEY_LOCATION_RIGHT],
		"action": [KEY_SHIFT, KEY_LOCATION_RIGHT],
		"dash": [KEY_ENTER, KEY_LOCATION_UNSPECIFIED],
	},
}

## Botones de joystick por POSICIÓN (Godot usa nombres Xbox para todos los mandos):
##   abajo   = A (Xbox) / Cruz (PlayStation)
##   derecha = B (Xbox) / Círculo (PlayStation)
##   izq.    = X (Xbox) / Cuadrado (PlayStation)
##   Start   = Menu (Xbox) / Options (PlayStation)
const JOY_GRAB := JOY_BUTTON_A
const JOY_ACTION := JOY_BUTTON_X
const JOY_DASH := JOY_BUTTON_B
const JOY_MENU_ACCEPT := JOY_BUTTON_A
const JOY_MENU_CANCEL := JOY_BUTTON_B
const _JOY_POLLED := [
	JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_START,
	JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT,
]

## Navegación de menús con joystick.
const MENU_STICK_THRESHOLD := 0.5
const MENU_REPEAT_DELAY := 0.4   ## Segundos manteniendo una dirección antes de repetir.
const MENU_REPEAT_RATE := 0.12   ## Segundos entre repeticiones.
const _UI_ACTIONS := [
	"ui_accept", "ui_select", "ui_cancel", "ui_up", "ui_down", "ui_left", "ui_right",
	"ui_focus_next", "ui_focus_prev", "ui_page_up", "ui_page_down", "ui_home", "ui_end",
]

var accepting_joins := true

var _devices: Array[String] = []    # dispositivo por slot: "kb1", "kb2", "joy:0", ...
var _inputs: Array[SlotInput] = []
var _joy_now := {}                  # joy_id -> {boton: bool} de este frame
var _joy_prev := {}                 # idem, frame anterior
var _menu_dir := Vector2i.ZERO
var _menu_repeat := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_keyboard_actions()
	_setup_pause_action()
	_strip_joypad_from_ui_actions()


func _physics_process(delta: float) -> void:
	_poll_joypads()
	for slot in _devices.size():
		_sample(slot)
	_check_joins()
	_update_menu_input(delta)
	_joy_prev = _joy_now.duplicate(true)


# --- API pública ---------------------------------------------------------------

func player_count() -> int:
	return _devices.size()


func get_input(slot: int) -> SlotInput:
	return _inputs[slot]


func color_for(slot: int) -> Color:
	return SLOT_COLORS[slot % SLOT_COLORS.size()]


func device_label(slot: int) -> String:
	var dev := _devices[slot]
	match dev:
		"kb1":
			return "Teclado izq."
		"kb2":
			return "Teclado der."
	var joy := int(dev.trim_prefix("joy:"))
	var joy_name := Input.get_joy_name(joy)
	if joy_name.is_empty():
		return "Joystick %d" % (joy + 1)
	return "Joystick %d (%s)" % [joy + 1, joy_name]


# --- Internos ------------------------------------------------------------------

func _setup_keyboard_actions() -> void:
	for kb: String in KEYBOARD_LAYOUTS:
		var layout: Dictionary = KEYBOARD_LAYOUTS[kb]
		for action_name: String in layout:
			var full := "%s_%s" % [kb, action_name]
			if InputMap.has_action(full):
				continue
			InputMap.add_action(full, 0.2)
			var spec: Array = layout[action_name]
			var ev := InputEventKey.new()
			ev.physical_keycode = spec[0]
			ev.location = spec[1]
			InputMap.action_add_event(full, ev)


## "pause": Esc o P en el teclado. El Start/Options de los joysticks se inyecta
## desde _update_menu_input().
func _setup_pause_action() -> void:
	if InputMap.has_action("pause"):
		return
	InputMap.add_action("pause")
	for keycode in [KEY_ESCAPE, KEY_P]:
		var key := InputEventKey.new()
		key.physical_keycode = keycode
		InputMap.action_add_event("pause", key)


func _strip_joypad_from_ui_actions() -> void:
	for action: String in _UI_ACTIONS:
		if not InputMap.has_action(action):
			continue
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				InputMap.action_erase_event(action, event)


## Traduce la lectura directa de TODOS los joysticks a acciones de menú.
func _update_menu_input(delta: float) -> void:
	var dir := Vector2i.ZERO
	var accept := false
	var cancel := false
	var pause := false
	for joy: int in _joy_now:
		if dir == Vector2i.ZERO:
			dir = _joy_menu_direction(joy)
		accept = accept or _joy_just(joy, JOY_MENU_ACCEPT)
		cancel = cancel or _joy_just(joy, JOY_MENU_CANCEL)
		pause = pause or _joy_just(joy, JOY_BUTTON_START)

	if dir != _menu_dir:
		_menu_dir = dir
		_menu_repeat = MENU_REPEAT_DELAY
		if dir != Vector2i.ZERO:
			_inject_direction(dir)
	elif dir != Vector2i.ZERO:
		_menu_repeat -= delta
		if _menu_repeat <= 0.0:
			_menu_repeat = MENU_REPEAT_RATE
			_inject_direction(dir)

	if accept:
		_inject("ui_accept")
	if cancel:
		_inject("ui_cancel")
	if pause:
		_inject("pause")


func _joy_menu_direction(joy: int) -> Vector2i:
	var v := Vector2(
		float(_joy_down(joy, JOY_BUTTON_DPAD_RIGHT)) - float(_joy_down(joy, JOY_BUTTON_DPAD_LEFT)),
		float(_joy_down(joy, JOY_BUTTON_DPAD_DOWN)) - float(_joy_down(joy, JOY_BUTTON_DPAD_UP)))
	var stick := Vector2(
		Input.get_joy_axis(joy, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(joy, JOY_AXIS_LEFT_Y))
	if v == Vector2.ZERO and stick.length() >= MENU_STICK_THRESHOLD:
		v = stick
	if v == Vector2.ZERO:
		return Vector2i.ZERO
	if absf(v.x) > absf(v.y):
		return Vector2i(int(signf(v.x)), 0)
	return Vector2i(0, int(signf(v.y)))


func _inject_direction(dir: Vector2i) -> void:
	if dir.x < 0:
		_inject("ui_left")
	elif dir.x > 0:
		_inject("ui_right")
	elif dir.y < 0:
		_inject("ui_up")
	else:
		_inject("ui_down")


func _inject(action: String) -> void:
	var press := InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)


func _poll_joypads() -> void:
	_joy_now.clear()
	for joy in Input.get_connected_joypads():
		var state := {}
		for button: int in _JOY_POLLED:
			state[button] = Input.is_joy_button_pressed(joy, button)
		_joy_now[joy] = state


func _joy_down(joy: int, button: int) -> bool:
	var state: Dictionary = _joy_now.get(joy, {})
	return state.get(button, false)


func _joy_just(joy: int, button: int) -> bool:
	var prev: Dictionary = _joy_prev.get(joy, {})
	return _joy_down(joy, button) and not prev.get(button, false)


func _sample(slot: int) -> void:
	var inp := _inputs[slot]
	var dev := _devices[slot]
	if dev.begins_with("kb"):
		inp.move = Input.get_vector(dev + "_left", dev + "_right", dev + "_up", dev + "_down")
		inp.grab_pressed = Input.is_action_just_pressed(dev + "_grab")
		inp.action_pressed = Input.is_action_just_pressed(dev + "_action")
		inp.action_held = Input.is_action_pressed(dev + "_action")
		inp.dash_pressed = Input.is_action_just_pressed(dev + "_dash")
		return

	var joy := int(dev.trim_prefix("joy:"))
	if not _joy_now.has(joy):
		inp.reset()  # joystick desconectado
		return
	var stick := Vector2(
		Input.get_joy_axis(joy, JOY_AXIS_LEFT_X),
		Input.get_joy_axis(joy, JOY_AXIS_LEFT_Y))
	if stick.length() < STICK_DEADZONE:
		stick = Vector2.ZERO
	var dpad := Vector2(
		float(_joy_down(joy, JOY_BUTTON_DPAD_RIGHT)) - float(_joy_down(joy, JOY_BUTTON_DPAD_LEFT)),
		float(_joy_down(joy, JOY_BUTTON_DPAD_DOWN)) - float(_joy_down(joy, JOY_BUTTON_DPAD_UP)))
	inp.move = (stick + dpad).limit_length(1.0)
	inp.grab_pressed = _joy_just(joy, JOY_GRAB)
	inp.action_pressed = _joy_just(joy, JOY_ACTION)
	inp.action_held = _joy_down(joy, JOY_ACTION)
	inp.dash_pressed = _joy_just(joy, JOY_DASH)


func _check_joins() -> void:
	if not accepting_joins:
		return
	for kb: String in KEYBOARD_LAYOUTS:
		if not _devices.has(kb) and Input.is_action_just_pressed(kb + "_grab"):
			_join(kb)
	for joy: int in _joy_now:
		var id := "joy:%d" % joy
		if not _devices.has(id) and _joy_just(joy, JOY_GRAB):
			_join(id)


func _join(device: String) -> void:
	if _devices.size() >= MAX_PLAYERS:
		return
	_devices.append(device)
	_inputs.append(SlotInput.new())
	player_joined.emit(_devices.size() - 1)

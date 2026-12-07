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
##
## Controles reasignables: los defaults están acá; los cambios del jugador se
## guardan en Settings (key_bindings / joy_bindings) y se aplican con apply_bindings().

signal player_joined(slot: int)
## Cualquier botón de joystick recién apretado (lo usa la pantalla de reasignación).
signal joy_button_just_pressed(joy: int, button: int)

const MAX_PLAYERS := 4
const STICK_DEADZONE := 0.25

const KEYBOARD_SCHEMES: Array[String] = ["kb1", "kb2"]
const MOVE_ACTIONS: Array[String] = ["up", "down", "left", "right"]
const BUTTON_ACTIONS: Array[String] = ["grab", "action", "dash"]

## Teclas por defecto, por posición física (layout US: anda igual en teclado latinoamericano).
## Cada entrada: [keycode físico, ubicación] (para distinguir Shift/Ctrl izquierdo y derecho).
const DEFAULT_KEYS := {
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
##   abajo = A / Cruz · derecha = B / Círculo · izquierda = X / Cuadrado · arriba = Y / Triángulo
const DEFAULT_JOY := {"grab": JOY_BUTTON_A, "action": JOY_BUTTON_X, "dash": JOY_BUTTON_B}

## Botones que se pueden asignar a acciones (Start queda reservado para la pausa).
const ASSIGNABLE_JOY_BUTTONS: Array[int] = [
	JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y,
	JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER,
	JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_BACK,
]
## Nombre de cada botón: [Xbox, PlayStation].
const JOY_BUTTON_NAMES := {
	JOY_BUTTON_A: ["A", "Cruz"],
	JOY_BUTTON_B: ["B", "Círculo"],
	JOY_BUTTON_X: ["X", "Cuadrado"],
	JOY_BUTTON_Y: ["Y", "Triángulo"],
	JOY_BUTTON_LEFT_SHOULDER: ["LB", "L1"],
	JOY_BUTTON_RIGHT_SHOULDER: ["RB", "R1"],
	JOY_BUTTON_LEFT_STICK: ["LS", "L3"],
	JOY_BUTTON_RIGHT_STICK: ["RS", "R3"],
	JOY_BUTTON_BACK: ["View", "Share"],
	JOY_BUTTON_START: ["Menu", "Options"],
}

## Menús: aceptar/volver fijos por posición (abajo = elegir, derecha = volver).
const JOY_MENU_ACCEPT := JOY_BUTTON_A
const JOY_MENU_CANCEL := JOY_BUTTON_B

## Navegación de menús con joystick.
const MENU_STICK_THRESHOLD := 0.5
const MENU_REPEAT_DELAY := 0.4   ## Segundos manteniendo una dirección antes de repetir.
const MENU_REPEAT_RATE := 0.12   ## Segundos entre repeticiones.
const _UI_ACTIONS := [
	"ui_accept", "ui_select", "ui_cancel", "ui_up", "ui_down", "ui_left", "ui_right",
	"ui_focus_next", "ui_focus_prev", "ui_page_up", "ui_page_down", "ui_home", "ui_end",
]
const _JOY_DPAD := [
	JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT,
]

var accepting_joins := true
## Se apaga mientras la pantalla de reasignación espera un botón.
var menu_input_enabled := true

var _devices: Array[String] = []    # dispositivo por slot: "kb1", "kb2", "joy:0", ...
var _inputs: Array[SlotInput] = []
var _profiles: Array[Dictionary] = []   # por slot: {"style": int, "color": int} (se elige en el lobby)
var _joy_now := {}                  # joy_id -> {boton: bool} de este frame
var _joy_prev := {}                 # idem, frame anterior
var _joy_map := DEFAULT_JOY.duplicate()
var _menu_dir := Vector2i.ZERO
var _menu_repeat := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_pause_action()
	_strip_joypad_from_ui_actions()
	apply_bindings()


func _physics_process(delta: float) -> void:
	_poll_joypads()
	for slot in _devices.size():
		_sample(slot)
	_check_joins()
	_emit_joy_presses()
	if menu_input_enabled:
		_update_menu_input(delta)
	_joy_prev = _joy_now.duplicate(true)


# --- API pública ---------------------------------------------------------------

func player_count() -> int:
	return _devices.size()


func get_input(slot: int) -> SlotInput:
	return _inputs[slot]


# --- Perfil de cada jugador (cocinero y color) ------------------------------------

func color_for(slot: int) -> Color:
	return ChefStyles.color(color_index_for(slot))


func color_index_for(slot: int) -> int:
	return _profiles[slot]["color"]


func style_for(slot: int) -> int:
	return _profiles[slot]["style"]


func cycle_style(slot: int, direction: int) -> void:
	_profiles[slot]["style"] = wrapi(style_for(slot) + direction, 0, ChefStyles.style_count())


## Pasa al siguiente color que no esté usando otro jugador.
func cycle_color(slot: int, direction: int) -> void:
	var index := color_index_for(slot)
	for _i in ChefStyles.color_count():
		index = wrapi(index + direction, 0, ChefStyles.color_count())
		if not _color_taken(index, slot):
			_profiles[slot]["color"] = index
			return


func _color_taken(color_index: int, except_slot: int) -> bool:
	for slot in _profiles.size():
		if slot != except_slot and color_index_for(slot) == color_index:
			return true
	return false



func device_label(slot: int) -> String:
	var dev := _devices[slot]
	match dev:
		"kb1":
			return I18n.t("Teclado izq.")
		"kb2":
			return I18n.t("Teclado der.")
	var joy := int(dev.trim_prefix("joy:"))
	var joy_name := Input.get_joy_name(joy)
	if joy_name.is_empty():
		return I18n.t("Joystick %d") % (joy + 1)
	return I18n.t("Joystick %d (%s)") % [joy + 1, joy_name]


## Texto "cómo sumarse", con las teclas/botones actuales.
func join_hint() -> String:
	return I18n.t("Para sumarte: %s (teclado izq.) · %s (teclado der.) · %s (joystick)") % [
		key_label("kb1", "grab"), key_label("kb2", "grab"), joy_label("grab")]


## Vibración en el joystick de un slot (no hace nada con teclado).
## weak/strong: 0..1, se escalan por la intensidad elegida en Opciones.
func rumble(slot: int, weak: float, strong: float, duration: float) -> void:
	if slot < 0 or slot >= _devices.size() or Settings.vibration <= 0.0:
		return
	var dev := _devices[slot]
	if not dev.begins_with("joy:"):
		return
	var k: float = Settings.vibration
	Input.start_joy_vibration(int(dev.trim_prefix("joy:")),
			clampf(weak * k, 0.0, 1.0), clampf(strong * k, 0.0, 1.0), duration)


func rumble_all(weak: float, strong: float, duration: float) -> void:
	for slot in _devices.size():
		rumble(slot, weak, strong, duration)


# --- Asignación de controles -----------------------------------------------------

func key_binding(scheme: String, action: String) -> Array:
	var key := "%s_%s" % [scheme, action]
	if Settings.key_bindings.has(key):
		return Settings.key_bindings[key]
	return DEFAULT_KEYS[scheme][action]


func joy_binding(action: String) -> int:
	return _joy_map.get(action, DEFAULT_JOY[action])


## Asigna una tecla. Si ya la usaba otra acción (de cualquiera de los dos teclados),
## esa otra acción se queda con la tecla vieja (intercambio).
func set_key_binding(scheme: String, action: String, keycode: int, location: int) -> void:
	var new_binding := [keycode, location]
	var old_binding := key_binding(scheme, action)
	for other_scheme in KEYBOARD_SCHEMES:
		for other_action: String in DEFAULT_KEYS[other_scheme]:
			if other_scheme == scheme and other_action == action:
				continue
			if _same_key(key_binding(other_scheme, other_action), new_binding):
				Settings.key_bindings["%s_%s" % [other_scheme, other_action]] = old_binding
	Settings.key_bindings["%s_%s" % [scheme, action]] = new_binding
	apply_bindings()


## Asigna un botón de joystick (para todos los mandos). Intercambia si hay conflicto.
func set_joy_binding(action: String, button: int) -> void:
	var old_button := joy_binding(action)
	for other: String in BUTTON_ACTIONS:
		if other != action and joy_binding(other) == button:
			Settings.joy_bindings[other] = old_button
	Settings.joy_bindings[action] = button
	apply_bindings()


func apply_bindings() -> void:
	for scheme in KEYBOARD_SCHEMES:
		for action: String in DEFAULT_KEYS[scheme]:
			var full := "%s_%s" % [scheme, action]
			if not InputMap.has_action(full):
				InputMap.add_action(full, 0.2)
			InputMap.action_erase_events(full)
			var spec := key_binding(scheme, action)
			var ev := InputEventKey.new()
			ev.physical_keycode = spec[0]
			ev.location = spec[1]
			InputMap.action_add_event(full, ev)
	_joy_map = DEFAULT_JOY.duplicate()
	for action: String in Settings.joy_bindings:
		if _joy_map.has(action):
			_joy_map[action] = int(Settings.joy_bindings[action])


## Nombre legible de la tecla asignada (según la distribución real del teclado).
func key_label(scheme: String, action: String) -> String:
	var spec := key_binding(scheme, action)
	return describe_key(int(spec[0]), int(spec[1]))


func describe_key(physical_keycode: int, location: int) -> String:
	var keycode := DisplayServer.keyboard_get_keycode_from_physical(physical_keycode as Key)
	var label := I18n.t(OS.get_keycode_string(keycode))
	match location:
		KEY_LOCATION_LEFT:
			return I18n.t("%s izq.") % label
		KEY_LOCATION_RIGHT:
			return I18n.t("%s der.") % label
	return label


## Nombre del botón de joystick asignado: "A / Cruz".
func joy_label(action: String) -> String:
	return joy_button_label(joy_binding(action))


func joy_button_label(button: int) -> String:
	var names: Array = JOY_BUTTON_NAMES.get(button, ["%d" % button, "%d" % button])
	return "%s / %s" % [names[0], I18n.t(names[1])]


func joy_button_name(button: int, playstation: bool) -> String:
	var names: Array = JOY_BUTTON_NAMES.get(button, ["%d" % button, "%d" % button])
	return I18n.t(names[1]) if playstation else str(names[0])


# --- Internos ------------------------------------------------------------------

func _same_key(a: Array, b: Array) -> bool:
	return int(a[0]) == int(b[0]) and int(a[1]) == int(b[1])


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
		for button: int in ASSIGNABLE_JOY_BUTTONS:
			state[button] = Input.is_joy_button_pressed(joy, button)
		for button: int in _JOY_DPAD:
			state[button] = Input.is_joy_button_pressed(joy, button)
		state[JOY_BUTTON_START] = Input.is_joy_button_pressed(joy, JOY_BUTTON_START)
		_joy_now[joy] = state


func _emit_joy_presses() -> void:
	for joy: int in _joy_now:
		var state: Dictionary = _joy_now[joy]
		for button: int in state:
			if _joy_just(joy, button):
				joy_button_just_pressed.emit(joy, button)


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
	inp.grab_pressed = _joy_just(joy, joy_binding("grab"))
	inp.action_pressed = _joy_just(joy, joy_binding("action"))
	inp.action_held = _joy_down(joy, joy_binding("action"))
	inp.dash_pressed = _joy_just(joy, joy_binding("dash"))


func _check_joins() -> void:
	if not accepting_joins:
		return
	for kb in KEYBOARD_SCHEMES:
		if not _devices.has(kb) and Input.is_action_just_pressed(kb + "_grab"):
			_join(kb)
	for joy: int in _joy_now:
		var id := "joy:%d" % joy
		if not _devices.has(id) and _joy_just(joy, joy_binding("grab")):
			_join(id)


func _join(device: String) -> void:
	if _devices.size() >= MAX_PLAYERS:
		return
	var slot := _devices.size()
	_devices.append(device)
	_inputs.append(SlotInput.new())
	var color_index := 0
	while _color_taken(color_index, slot) and color_index < ChefStyles.color_count() - 1:
		color_index += 1
	_profiles.append({"style": slot % ChefStyles.style_count(), "color": color_index})
	player_joined.emit(slot)
	rumble(_devices.size() - 1, 0.4, 0.2, 0.15)

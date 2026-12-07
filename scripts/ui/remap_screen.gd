class_name RemapScreen
extends CanvasLayer
## Reasignación de controles: teclado izquierdo, teclado derecho y joystick.
##
## Elegís una casilla, apretás la tecla/botón nuevo y listo. Si ya lo usaba otra
## acción, se intercambian. Esc (teclado) u Options/Menu (joystick) cancela.
## El movimiento del joystick (stick/cruceta) no se reasigna.

signal closed

const ACTION_NAMES := {
	"up": "Arriba", "down": "Abajo", "left": "Izquierda", "right": "Derecha",
	"grab": "Agarrar / soltar", "action": "Tirar / picar / matafuego", "dash": "Dash",
}
const LISTEN_GRACE := 0.2   ## Ignora la misma tecla/botón que abrió la escucha.

var _cells := {}            # "kb1:grab" / "joy:grab" -> Button
var _listening := {}        # {"scheme": "kb1"/"joy", "action": "grab", "button": Button}
var _listen_time := 0.0
var _first_focus: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 21

	var screen := UiTheme.build_screen(self, "Reasignar controles")
	var content: VBoxContainer = screen["content"]
	var footer: HBoxContainer = screen["footer"]

	var help := UiTheme.make_label(
			"Elegí una casilla y apretá la tecla o el botón nuevo. Si ya estaba en uso, se intercambian.",
			18)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size = Vector2(UiTheme.CONTENT_WIDTH, 0)
	content.add_child(help)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)

	for header in ["", "Teclado izq.", "Teclado der.", "Joystick"]:
		var label := UiTheme.make_section_label(header)
		grid.add_child(label)

	for action: String in PlayerSlots.MOVE_ACTIONS + PlayerSlots.BUTTON_ACTIONS:
		grid.add_child(UiTheme.make_label(ACTION_NAMES[action], 20, HORIZONTAL_ALIGNMENT_LEFT))
		for scheme in PlayerSlots.KEYBOARD_SCHEMES:
			grid.add_child(_make_cell(scheme, action))
		if PlayerSlots.BUTTON_ACTIONS.has(action):
			grid.add_child(_make_cell("joy", action))
		else:
			grid.add_child(UiTheme.make_label("Stick / cruceta", 18, HORIZONTAL_ALIGNMENT_LEFT))

	var reset := UiTheme.make_button("Restablecer", Vector2(260, 56))
	reset.pressed.connect(_reset)
	footer.add_child(reset)
	var back := UiTheme.make_button("Volver", Vector2(260, 56))
	back.pressed.connect(close)
	footer.add_child(back)

	PlayerSlots.joy_button_just_pressed.connect(_on_joy_button)
	_first_focus.grab_focus.call_deferred()


func _exit_tree() -> void:
	PlayerSlots.menu_input_enabled = true


func _process(delta: float) -> void:
	if not _listening.is_empty():
		_listen_time += delta


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_cells()


func _input(event: InputEvent) -> void:
	if _listening.is_empty() or _listen_time < LISTEN_GRACE:
		return
	if not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
	var key := event as InputEventKey
	get_viewport().set_input_as_handled()
	if key.physical_keycode == KEY_ESCAPE:
		_stop_listening()
		return
	if _listening["scheme"] == "joy":
		return  # esperando un botón de joystick
	PlayerSlots.set_key_binding(_listening["scheme"], _listening["action"],
			key.physical_keycode, key.location)
	_stop_listening()


func _unhandled_input(event: InputEvent) -> void:
	if _listening.is_empty() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	Settings.save()
	closed.emit()
	queue_free()


func _make_cell(scheme: String, action: String) -> Button:
	var cell := UiTheme.make_button("", Vector2(220, 46))
	cell.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	cell.pressed.connect(_start_listening.bind(scheme, action, cell))
	_cells["%s:%s" % [scheme, action]] = cell
	_set_cell_text(scheme, action, cell)
	if _first_focus == null:
		_first_focus = cell
	return cell


func _set_cell_text(scheme: String, action: String, cell: Button) -> void:
	if scheme == "joy":
		cell.text = PlayerSlots.joy_label(action)
	else:
		cell.text = PlayerSlots.key_label(scheme, action)


func _refresh_cells() -> void:
	for id: String in _cells:
		var parts := id.split(":")
		_set_cell_text(parts[0], parts[1], _cells[id])


func _start_listening(scheme: String, action: String, cell: Button) -> void:
	if not _listening.is_empty():
		return
	_listening = {"scheme": scheme, "action": action, "button": cell}
	_listen_time = 0.0
	PlayerSlots.menu_input_enabled = false
	if scheme == "joy":
		cell.text = I18n.t("Apretá un botón…")
	else:
		cell.text = I18n.t("Apretá una tecla…")


func _stop_listening() -> void:
	var cell: Button = _listening.get("button")
	_listening = {}
	PlayerSlots.menu_input_enabled = true
	Settings.save()
	_refresh_cells()
	if cell != null:
		cell.grab_focus()


func _on_joy_button(_joy: int, button: int) -> void:
	if _listening.is_empty() or _listen_time < LISTEN_GRACE:
		return
	if button == JOY_BUTTON_START:
		_stop_listening()  # cancelar
		return
	if _listening["scheme"] != "joy" or not PlayerSlots.ASSIGNABLE_JOY_BUTTONS.has(button):
		return
	PlayerSlots.set_joy_binding(_listening["action"], button)
	_stop_listening()


func _reset() -> void:
	Settings.reset_bindings()
	Settings.apply()
	Settings.save()
	_refresh_cells()

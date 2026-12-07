class_name ControlsScreen
extends CanvasLayer
## Pantalla de controles: teclado (izq. y der.), Xbox y PlayStation por separado.
## Muestra la asignación ACTUAL (incluye lo reasignado en Opciones).
## Los botones de joystick se leen por POSICIÓN, así que cualquier mando anda igual.

signal closed

const HEADERS := ["", "Teclado izq.", "Teclado der.", "Xbox", "PlayStation"]

var _grid: GridContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20

	var screen := UiTheme.build_screen(self, "Controles")
	var content: VBoxContainer = screen["content"]
	var footer: HBoxContainer = screen["footer"]

	var panel := PanelContainer.new()
	content.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	panel.add_child(margin)

	_grid = GridContainer.new()
	_grid.columns = HEADERS.size()
	_grid.add_theme_constant_override("h_separation", 32)
	_grid.add_theme_constant_override("v_separation", 12)
	margin.add_child(_grid)
	_fill_grid()

	var footnote := UiTheme.make_label(
			"Cualquier dispositivo libre se suma apretando \"agarrar\" (menú o partida). Se reasignan en Opciones.",
			18)
	footnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footnote.custom_minimum_size = Vector2(UiTheme.CONTENT_WIDTH, 0)
	content.add_child(footnote)

	var back := UiTheme.make_button("Volver")
	back.pressed.connect(close)
	footer.add_child(back)
	back.grab_focus.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_fill_grid()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	closed.emit()
	queue_free()


func _fill_grid() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()

	for header: String in HEADERS:
		_grid.add_child(UiTheme.make_section_label(header))

	var stick := I18n.t("Stick izq. / cruceta")
	_add_row("Moverse", _move_label("kb1"), _move_label("kb2"), stick, stick)
	_add_action_row("Sumarse · agarrar · soltar", "grab")
	_add_action_row("Tirar · picar · matafuego", "action")
	_add_action_row("Dash", "dash")
	_add_row("Pausa", "Esc / P", "Esc / P",
			PlayerSlots.joy_button_name(JOY_BUTTON_START, false),
			PlayerSlots.joy_button_name(JOY_BUTTON_START, true))
	_add_row("Menús: elegir", I18n.t("Enter / Espacio"), I18n.t("Enter / Espacio"),
			PlayerSlots.joy_button_name(PlayerSlots.JOY_MENU_ACCEPT, false),
			PlayerSlots.joy_button_name(PlayerSlots.JOY_MENU_ACCEPT, true))
	_add_row("Menús: volver", "Esc", "Esc",
			PlayerSlots.joy_button_name(PlayerSlots.JOY_MENU_CANCEL, false),
			PlayerSlots.joy_button_name(PlayerSlots.JOY_MENU_CANCEL, true))


func _add_action_row(title: String, action: String) -> void:
	var button := PlayerSlots.joy_binding(action)
	_add_row(title, PlayerSlots.key_label("kb1", action), PlayerSlots.key_label("kb2", action),
			PlayerSlots.joy_button_name(button, false), PlayerSlots.joy_button_name(button, true))


## Fila: la primera celda es una clave traducible; el resto ya viene armado.
func _add_row(title: String, kb1: String, kb2: String, xbox: String, playstation: String) -> void:
	_grid.add_child(UiTheme.make_label(title, 20, HORIZONTAL_ALIGNMENT_LEFT))
	for cell in [kb1, kb2, xbox, playstation]:
		var label := UiTheme.make_label(cell, 20, HORIZONTAL_ALIGNMENT_LEFT)
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_grid.add_child(label)


## "W A S D", "Flechas" o las cuatro teclas que haya elegido el jugador.
func _move_label(scheme: String) -> String:
	var keys: PackedStringArray = []
	for action in ["up", "left", "down", "right"]:
		keys.append(PlayerSlots.key_label(scheme, action))
	if keys == PackedStringArray([I18n.t("Up"), I18n.t("Left"), I18n.t("Down"), I18n.t("Right")]):
		return I18n.t("Flechas")
	return " ".join(keys)

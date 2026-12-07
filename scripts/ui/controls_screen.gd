class_name ControlsScreen
extends CanvasLayer
## Pantalla de controles: teclado (izq. y der.), Xbox y PlayStation por separado.
## Los botones de joystick se leen por POSICIÓN, así que cualquier mando anda igual.

signal closed

const HEADERS := ["", "Teclado izq.", "Teclado der.", "Xbox", "PlayStation"]
const ROWS := [
	["Moverse", "W A S D", "Flechas", "Stick izq. / cruceta", "Stick izq. / cruceta"],
	["Sumarse · agarrar · soltar", "Espacio", "Ctrl der.", "A", "Cruz"],
	["Tirar · picar · matafuego", "Shift izq.", "Shift der.", "X", "Cuadrado"],
	["Dash", "Ctrl izq.", "Enter", "B", "Círculo"],
	["Pausa", "Esc / P", "Esc / P", "Menu", "Options"],
	["Menús: elegir", "Enter / Espacio", "Enter / Espacio", "A", "Cruz"],
	["Menús: volver", "Esc", "Esc", "B", "Círculo"],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.make()
	add_child(root)

	var bg := ColorRect.new()
	bg.color = Color(UiTheme.BG_COLOR, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	center.add_child(column)

	column.add_child(UiTheme.make_label("Controles", 48))

	var panel := PanelContainer.new()
	column.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	panel.add_child(margin)

	var grid := GridContainer.new()
	grid.columns = HEADERS.size()
	grid.add_theme_constant_override("h_separation", 36)
	grid.add_theme_constant_override("v_separation", 12)
	margin.add_child(grid)

	for header: String in HEADERS:
		var label := UiTheme.make_label(header, 22, HORIZONTAL_ALIGNMENT_LEFT)
		label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
		grid.add_child(label)
	for row: Array in ROWS:
		for cell: String in row:
			grid.add_child(UiTheme.make_label(cell, 20, HORIZONTAL_ALIGNMENT_LEFT))

	column.add_child(UiTheme.make_label(
			"Cualquier dispositivo libre se suma apretando \"agarrar\" (menú o partida).", 18))

	var back_holder := CenterContainer.new()
	var back := UiTheme.make_button("Volver")
	back.pressed.connect(close)
	back_holder.add_child(back)
	column.add_child(back_holder)

	back.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	closed.emit()
	queue_free()

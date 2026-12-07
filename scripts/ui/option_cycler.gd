class_name OptionCycler
extends Button
## Fila de opción estilo consola: "Etiqueta:   <  valor  >".
## Izquierda/derecha (teclado o joystick) cambia el valor; aceptar o click avanza.
## Etiqueta y valores se escriben en castellano y se traducen al mostrarse.

signal value_changed(index: int)

var label_text := ""
var values: PackedStringArray = []
var index := 0


func setup(label: String, value_names: PackedStringArray, current_index: int) -> OptionCycler:
	label_text = label
	values = value_names
	index = clampi(current_index, 0, maxi(values.size() - 1, 0))
	return self


func _ready() -> void:
	custom_minimum_size = Vector2(UiTheme.CONTENT_WIDTH, 50)
	focus_mode = Control.FOCUS_ALL
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # el texto se arma traducido
	pressed.connect(_step.bind(1))
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh()


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left", true):
		_step(-1)
		accept_event()
	elif event.is_action_pressed("ui_right", true):
		_step(1)
		accept_event()


func set_index(new_index: int) -> void:
	index = clampi(new_index, 0, maxi(values.size() - 1, 0))
	_refresh()


func _step(delta: int) -> void:
	if values.is_empty():
		return
	index = wrapi(index + delta, 0, values.size())
	_refresh()
	value_changed.emit(index)


func _refresh() -> void:
	var value := values[index] if index < values.size() else ""
	text = "%s:     <  %s  >" % [I18n.t(label_text), I18n.t(value)]

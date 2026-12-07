class_name PauseMenu
extends CanvasLayer
## Menú de pausa (Esc / P / Start) y pantalla de resultados al terminar el nivel.
##
## Pausa:      Continuar · Reiniciar · Controles · Opciones · Elegir nivel · Cambiar cocineros · Salir
## Resultados: Reintentar · Siguiente nivel · ... (lo mismo, sin Continuar)
##
## Corre con PROCESS_MODE_ALWAYS para seguir funcionando con el árbol pausado.
## Si no entra en la ventana (ej. resultados a 720p), la zona central scrollea.

enum Mode { HIDDEN, PAUSED, RESULTS }

const RESULTS_INPUT_LOCK := 1.2  ## Para no apretar un botón sin querer al terminar.

var level: Level
var mode := Mode.HIDDEN

var _title: Label
var _continue_button: Button
var _restart_button: Button
var _next_button: Button
var _menu_button: Button
var _quit_button: Button
var _buttons: Array[Button] = []
var _content: Control          ## Se oculta mientras Controles/Opciones están abiertas.
var _sub_screen_open := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	visible = false

	var screen := UiTheme.build_screen(self, "", false)
	_content = screen["root"]
	var column: VBoxContainer = screen["content"]
	column.add_theme_constant_override("separation", 12)

	_title = UiTheme.make_label("", 44)
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # se arma traducido
	column.add_child(_title)

	_continue_button = _add_button(column, "Continuar", resume)
	_restart_button = _add_button(column, "Reiniciar", Game.restart_level)
	_next_button = _add_button(column, "Siguiente nivel", Game.play_next_level)
	var controls_button := _add_button(column, "Controles", Callable())
	controls_button.pressed.connect(_open_sub_screen.bind(ControlsScreen, controls_button))
	var options_button := _add_button(column, "Opciones", Callable())
	options_button.pressed.connect(_open_sub_screen.bind(OptionsScreen, options_button))
	_menu_button = _add_button(column, "Elegir nivel", Game.go_to_level_select)
	_add_button(column, "Cambiar cocineros", Game.go_to_lobby)
	_quit_button = _add_button(column, "Salir del juego", Game.quit_game)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_title()


func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.RESULTS or _sub_screen_open:
		return
	if event.is_action_pressed("pause"):
		if mode == Mode.PAUSED:
			resume()
		else:
			open_pause()
		get_viewport().set_input_as_handled()
	elif mode == Mode.PAUSED and event.is_action_pressed("ui_cancel"):
		resume()
		get_viewport().set_input_as_handled()


func open_pause() -> void:
	if level != null and level.state == Level.State.FINISHED:
		return
	mode = Mode.PAUSED
	_refresh_title()
	_set_shown(_continue_button, true)
	_restart_button.text = "Reiniciar"
	_set_shown(_next_button, false)
	get_tree().paused = true
	visible = true
	_continue_button.grab_focus()


func resume() -> void:
	mode = Mode.HIDDEN
	visible = false
	get_viewport().gui_release_focus()
	get_tree().paused = false


func show_results() -> void:
	mode = Mode.RESULTS
	_refresh_title()
	_set_shown(_continue_button, false)
	_restart_button.text = "Reintentar"
	_set_shown(_next_button, Game.has_next_level())
	visible = true
	_set_buttons_enabled(false)
	await get_tree().create_timer(RESULTS_INPUT_LOCK, true).timeout
	if not is_inside_tree():
		return
	_set_buttons_enabled(true)
	if _next_button.is_visible_in_tree():
		_next_button.grab_focus()
	else:
		_restart_button.grab_focus()


func _refresh_title() -> void:
	match mode:
		Mode.PAUSED:
			_title.text = I18n.t("Pausa")
		Mode.RESULTS:
			_title.text = level.results_text() if level != null else ""


func _add_button(parent: Control, text: String, action: Callable) -> Button:
	var holder := CenterContainer.new()
	var button := UiTheme.make_button(text)
	if action.is_valid():
		button.pressed.connect(action)
	holder.add_child(button)
	parent.add_child(holder)
	_buttons.append(button)
	return button


func _set_buttons_enabled(enabled: bool) -> void:
	for button in _buttons:
		button.disabled = not enabled
		button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE


## Los botones van dentro de un CenterContainer: se oculta el contenedor entero.
func _set_shown(button: Button, shown: bool) -> void:
	(button.get_parent() as Control).visible = shown


## Abre Controles u Opciones arriba de este menú; al cerrar vuelve el foco al botón.
func _open_sub_screen(screen_class: GDScript, opener: Button) -> void:
	var screen: CanvasLayer = screen_class.new()
	_sub_screen_open = true
	_content.visible = false
	screen.connect("closed", func() -> void:
		_content.visible = true
		_sub_screen_open = false
		opener.grab_focus())
	add_child(screen)

class_name MainMenu
extends Control
## Menú principal: Jugar (-> lobby), Controles, Opciones, Salir.
##
## Se navega con el foco de la UI de Godot (acciones ui_*): flechas + Enter/Espacio,
## cualquier joystick (cruceta/stick + A/Cruz) o mouse.

var _root: Control           ## Se oculta mientras hay una sub-pantalla abierta.


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var screen := UiTheme.build_screen(self, "")
	_root = screen["root"]
	var content: VBoxContainer = screen["content"]
	content.add_theme_constant_override("separation", 16)

	var title := UiTheme.make_label("Bardo en la Cocina", 80)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # es el nombre del juego
	content.add_child(title)
	var subtitle := UiTheme.make_label("Co-op caótico de cocina para 1 a 4 jugadores", 22)
	content.add_child(subtitle)
	content.add_child(Control.new())  # aire

	var play := _add_button(content, "Jugar")
	play.pressed.connect(Game.go_to_lobby)
	var controls := _add_button(content, "Controles")
	controls.pressed.connect(_open_sub_screen.bind(ControlsScreen, controls))
	var options := _add_button(content, "Opciones")
	options.pressed.connect(_open_sub_screen.bind(OptionsScreen, options))
	var quit := _add_button(content, "Salir del juego")
	quit.pressed.connect(Game.quit_game)

	play.grab_focus.call_deferred()


func _add_button(parent: Control, text: String) -> Button:
	var holder := CenterContainer.new()
	var button := UiTheme.make_button(text, Vector2(360, 60))
	holder.add_child(button)
	parent.add_child(holder)
	return button


## Abre Controles u Opciones arriba del menú; al cerrar vuelve el foco al botón.
func _open_sub_screen(screen_class: GDScript, opener: Button) -> void:
	var screen: CanvasLayer = screen_class.new()
	_root.visible = false
	screen.connect("closed", func() -> void:
		_root.visible = true
		opener.grab_focus())
	add_child(screen)

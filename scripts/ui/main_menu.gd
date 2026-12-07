class_name MainMenu
extends Control
## Menú principal: título, selector de niveles (con estrellas y récord),
## jugadores sumados, controles, opciones y salir.
##
## Se navega con el foco de la UI de Godot (acciones ui_*): flechas + Enter/Espacio,
## cualquier joystick (cruceta/stick + A/Cruz) o mouse. Si los niveles no entran
## en la ventana, la zona central scrollea.

const COLUMNS := 4

var _players_label: Label
var _first_button: Button
var _root: Control           ## Se oculta mientras hay una sub-pantalla abierta.
var _level_buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var screen := UiTheme.build_screen(self, "")
	_root = screen["root"]
	var content: VBoxContainer = screen["content"]
	var footer: HBoxContainer = screen["footer"]
	content.add_theme_constant_override("separation", 22)

	var title := UiTheme.make_label("Bardo en la Cocina", 72)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # es el nombre del juego
	content.add_child(title)
	content.add_child(UiTheme.make_label("Elegí un nivel", 28))

	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	var grid_center := CenterContainer.new()
	grid_center.add_child(grid)
	content.add_child(grid_center)

	for i in Game.level_count():
		var button := UiTheme.make_button("", Vector2(260, 170))
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.pressed.connect(Game.play_level.bind(i))
		grid.add_child(button)
		_level_buttons.append(button)
		if _first_button == null:
			_first_button = button
	_refresh_level_texts()

	_players_label = UiTheme.make_label("", 22)
	_players_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	content.add_child(_players_label)

	var controls_button := UiTheme.make_button("Controles", Vector2(240, 56))
	controls_button.pressed.connect(_open_sub_screen.bind(ControlsScreen, controls_button))
	footer.add_child(controls_button)

	var options_button := UiTheme.make_button("Opciones", Vector2(240, 56))
	options_button.pressed.connect(_open_sub_screen.bind(OptionsScreen, options_button))
	footer.add_child(options_button)

	var quit_button := UiTheme.make_button("Salir del juego", Vector2(240, 56))
	quit_button.pressed.connect(Game.quit_game)
	footer.add_child(quit_button)

	if _first_button != null:
		_first_button.grab_focus.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_level_texts()


func _process(_delta: float) -> void:
	var count: int = PlayerSlots.player_count()
	if count == 0:
		_players_label.text = PlayerSlots.join_hint()
		return
	var names: PackedStringArray = []
	for slot in count:
		names.append(PlayerSlots.device_label(slot))
	_players_label.text = I18n.t("Jugadores (%d/4): %s") % [count, ", ".join(names)]


func _refresh_level_texts() -> void:
	for i in _level_buttons.size():
		var data: LevelData = Game.load_level(i)
		var stars: int = SaveService.best_stars(data.level_id)
		var best: int = SaveService.best_score(data.level_id)
		var text := "%s\n%s\n%s" % [data.level_id, I18n.t(data.display_name), UiTheme.stars_text(stars)]
		text += "\n" + (I18n.t("Récord: %d") % best if best > 0 else I18n.t("Sin jugar"))
		_level_buttons[i].text = text


## Abre Controles u Opciones arriba del menú; al cerrar vuelve el foco al botón.
func _open_sub_screen(screen_class: GDScript, opener: Button) -> void:
	var screen: CanvasLayer = screen_class.new()
	_root.visible = false
	screen.connect("closed", func() -> void:
		_root.visible = true
		opener.grab_focus())
	add_child(screen)

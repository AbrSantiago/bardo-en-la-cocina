class_name MainMenu
extends Control
## Menú principal: título, selector de niveles (con estrellas y récord),
## jugadores sumados y salir.
##
## Se navega con el foco de la UI de Godot (acciones ui_*), así que anda con
## flechas + Enter/Espacio, con cualquier joystick (cruceta/stick + A) y con mouse.

const COLUMNS := 4

var _players_label: Label
var _first_button: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.make()

	var bg := ColorRect.new()
	bg.color = UiTheme.BG_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 28)
	center.add_child(column)

	column.add_child(UiTheme.make_label("Bardo en la Cocina", 72))
	column.add_child(UiTheme.make_label("Elegí un nivel", 28))

	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	var grid_center := CenterContainer.new()
	grid_center.add_child(grid)
	column.add_child(grid_center)

	for i in Game.level_count():
		var button := _make_level_button(i)
		grid.add_child(button)
		if _first_button == null:
			_first_button = button

	_players_label = UiTheme.make_label("", 22)
	column.add_child(_players_label)

	var quit_center := CenterContainer.new()
	var quit_button := UiTheme.make_button("Salir del juego")
	quit_button.pressed.connect(Game.quit_game)
	quit_center.add_child(quit_button)
	column.add_child(quit_center)

	if _first_button != null:
		_first_button.grab_focus.call_deferred()


func _process(_delta: float) -> void:
	var count: int = PlayerSlots.player_count()
	if count == 0:
		_players_label.text = "Para sumarte: Espacio (teclado izq.) · Ctrl der. (teclado der.) · A (joystick)"
		return
	var names: PackedStringArray = []
	for slot in count:
		names.append(PlayerSlots.device_label(slot))
	_players_label.text = "Jugadores (%d/4): %s" % [count, ", ".join(names)]


func _make_level_button(index: int) -> Button:
	var data: LevelData = Game.load_level(index)
	var stars: int = SaveService.best_stars(data.level_id)
	var best: int = SaveService.best_score(data.level_id)
	var text := "%s\n%s\n%s" % [data.level_id, data.display_name, UiTheme.stars_text(stars)]
	text += "\nRécord: %d" % best if best > 0 else "\nSin jugar"
	var button := UiTheme.make_button(text, Vector2(260, 170))
	button.pressed.connect(Game.play_level.bind(index))
	return button

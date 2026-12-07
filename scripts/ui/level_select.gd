class_name LevelSelect
extends Control
## Selección de nivel, agrupada por secciones, con estrellas, récord y candados.
## Se llega desde el lobby (y desde la pausa/resultados con "Elegir nivel").

const COLUMNS := 4

var _sections_box: VBoxContainer
var _first_focus: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var screen := UiTheme.build_screen(self, "Elegí un nivel")
	_sections_box = screen["content"]
	_sections_box.add_theme_constant_override("separation", 18)
	var footer: HBoxContainer = screen["footer"]

	var back := UiTheme.make_button("Volver al lobby", Vector2(300, 56))
	back.pressed.connect(Game.go_to_lobby)
	footer.add_child(back)

	_build()
	if _first_focus != null:
		_first_focus.grab_focus.call_deferred()
	else:
		back.grab_focus.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_build()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		Game.go_to_lobby()
		get_viewport().set_input_as_handled()


func _build() -> void:
	var had_focus := get_viewport().gui_get_focus_owner()
	var focused_index := -1
	if had_focus != null and had_focus.has_meta("level_index"):
		focused_index = had_focus.get_meta("level_index")
	for child in _sections_box.get_children():
		_sections_box.remove_child(child)
		child.queue_free()
	_first_focus = null

	for section in Game.section_count():
		var header := UiTheme.make_section_label("")
		header.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		header.add_theme_font_size_override("font_size", 28)
		header.text = "%d · %s     ★ %d/%d" % [section + 1, I18n.t(Game.section_name(section)),
				Game.section_stars(section), Game.section_max_stars(section)]
		_sections_box.add_child(header)

		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 16)
		_sections_box.add_child(grid)

		for index in Game.section_levels(section):
			var button := _make_level_button(index)
			grid.add_child(button)
			if Game.is_unlocked(index) and (_first_focus == null or index == Game.current_level_index):
				_first_focus = button
			if index == focused_index:
				button.grab_focus.call_deferred()


func _make_level_button(index: int) -> Button:
	var data: LevelData = Game.load_level(index)
	var button := UiTheme.make_button("", Vector2(270, 170))
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.set_meta("level_index", index)
	var text := "%s\n%s\n" % [data.level_id, I18n.t(data.display_name)]
	if Game.is_unlocked(index):
		var best: int = SaveService.best_score(data.level_id)
		text += UiTheme.stars_text(Game.level_stars(index)) + "\n"
		text += I18n.t("Récord: %d") % best if best > 0 else I18n.t("Sin jugar")
		button.pressed.connect(Game.play_level.bind(index))
	else:
		text += I18n.t("BLOQUEADO") + "\n" + Game.unlock_reason(index)
		button.modulate = Color(1, 1, 1, 0.55)
		# Sigue pudiendo tener foco (para leer el requisito), pero no hace nada.
	button.text = text
	return button

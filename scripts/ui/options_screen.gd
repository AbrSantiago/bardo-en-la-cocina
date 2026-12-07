class_name OptionsScreen
extends CanvasLayer
## Pantalla de opciones. Se abre arriba de cualquier menú, aplica y guarda
## cada cambio al instante, y emite `closed` al volver.
## El contenido scrollea solo si no entra en la ventana.

signal closed

var _first_focus: Control
var _resolution_row: OptionCycler
var _resolutions: Array[Vector2i] = []
var _sub_screen_open := false
var _root: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20

	var screen := UiTheme.build_screen(self, "Opciones")
	_root = screen["root"]
	var content: VBoxContainer = screen["content"]
	var footer: HBoxContainer = screen["footer"]

	# --- Idioma ---
	content.add_child(UiTheme.make_section_label("Idioma"))
	var language := LanguageSwitch.new()
	content.add_child(language)
	_first_focus = language.first_button

	# --- Video ---
	content.add_child(UiTheme.make_section_label("Video"))

	var mode_row := _add_row(content, "Modo de ventana", Settings.WINDOW_MODE_NAMES,
			Settings.WINDOW_MODES.find(Settings.window_mode))
	mode_row.value_changed.connect(func(i: int) -> void:
		Settings.window_mode = Settings.WINDOW_MODES[i]
		_refresh_resolution_label()
		_commit())

	_resolutions = Settings.available_resolutions()
	var res_names: PackedStringArray = []
	for res in _resolutions:
		res_names.append("%d × %d" % [res.x, res.y])
	_resolution_row = _add_row(content, "Resolución", res_names, _resolutions.find(Settings.resolution))
	_resolution_row.value_changed.connect(func(i: int) -> void:
		Settings.resolution = _resolutions[i]
		_commit())
	_refresh_resolution_label()

	var vsync_row := _add_row(content, "VSync", Settings.VSYNC_NAMES,
			Settings.VSYNC_MODES.find(Settings.vsync))
	vsync_row.value_changed.connect(func(i: int) -> void:
		Settings.vsync = Settings.VSYNC_MODES[i]
		_commit())

	var fps_names: PackedStringArray = []
	for limit in Settings.FPS_LIMITS:
		fps_names.append("Sin límite" if limit == 0 else str(limit))
	var fps_row := _add_row(content, "Tope de FPS", fps_names,
			maxi(Settings.FPS_LIMITS.find(Settings.fps_limit), 0))
	fps_row.value_changed.connect(func(i: int) -> void:
		Settings.fps_limit = Settings.FPS_LIMITS[i]
		_commit())

	var show_fps_row := _add_row(content, "Mostrar FPS", ["No", "Sí"], 1 if Settings.show_fps else 0)
	show_fps_row.value_changed.connect(func(i: int) -> void:
		Settings.show_fps = i == 1
		_commit())

	var msaa_row := _add_row(content, "Antialiasing (MSAA)", Settings.MSAA_NAMES, Settings.msaa)
	msaa_row.value_changed.connect(func(i: int) -> void:
		Settings.msaa = i
		_commit())

	var scale_row := _add_row(content, "Escala de render 3D",
			_percent_names(Settings.RENDER_SCALES),
			_closest_index(Settings.RENDER_SCALES, Settings.render_scale))
	scale_row.value_changed.connect(func(i: int) -> void:
		Settings.render_scale = Settings.RENDER_SCALES[i]
		_commit())

	var shadows_row := _add_row(content, "Sombras", ["No", "Sí"], 1 if Settings.shadows else 0)
	shadows_row.value_changed.connect(func(i: int) -> void:
		Settings.shadows = i == 1
		_commit())

	var outlines_row := _add_row(content, "Contornos", ["No", "Sí"], 1 if Settings.outlines else 0)
	outlines_row.value_changed.connect(func(i: int) -> void:
		Settings.outlines = i == 1
		_commit())

	var ssao_row := _add_row(content, "Oclusión ambiental (SSAO)", ["No", "Sí"], 1 if Settings.ssao else 0)
	ssao_row.value_changed.connect(func(i: int) -> void:
		Settings.ssao = i == 1
		_commit())

	var hint := UiTheme.make_label(
			"Con VSync activada, el juego va a los Hz de tu monitor y el tope de FPS solo sirve si es más bajo.",
			16)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(UiTheme.CONTENT_WIDTH, 0)
	content.add_child(hint)

	# --- Audio ---
	content.add_child(UiTheme.make_section_label("Audio"))
	var volume_names: PackedStringArray = []
	for step in Settings.VOLUME_STEPS + 1:
		volume_names.append("%d %%" % (step * 100 / Settings.VOLUME_STEPS))
	var volume_row := _add_row(content, "Volumen general", volume_names,
			roundi(Settings.master_volume * Settings.VOLUME_STEPS))
	volume_row.value_changed.connect(func(i: int) -> void:
		Settings.master_volume = float(i) / Settings.VOLUME_STEPS
		_commit())

	# --- Accesibilidad ---
	content.add_child(UiTheme.make_section_label("Accesibilidad"))
	var vibration_names: PackedStringArray = []
	for level in Settings.VIBRATION_LEVELS:
		vibration_names.append("Desactivada" if level == 0.0 else "%d %%" % roundi(level * 100.0))
	var vibration_row := _add_row(content, "Vibración", vibration_names,
			_closest_index(Settings.VIBRATION_LEVELS, Settings.vibration))
	vibration_row.value_changed.connect(func(i: int) -> void:
		Settings.vibration = Settings.VIBRATION_LEVELS[i]
		_commit()
		PlayerSlots.rumble_all(0.5, 0.5, 0.2))  # para sentir la intensidad elegida

	var ui_row := _add_row(content, "Tamaño de la interfaz", _percent_names(Settings.UI_SCALES),
			_closest_index(Settings.UI_SCALES, Settings.ui_scale))
	ui_row.value_changed.connect(func(i: int) -> void:
		Settings.ui_scale = Settings.UI_SCALES[i]
		_commit())

	# --- Controles ---
	content.add_child(UiTheme.make_section_label("Controles"))
	var remap_button := UiTheme.make_button("Reasignar controles", Vector2(UiTheme.CONTENT_WIDTH, 50))
	remap_button.pressed.connect(_open_remap.bind(remap_button))
	content.add_child(remap_button)

	var back := UiTheme.make_button("Volver")
	back.pressed.connect(close)
	footer.add_child(back)

	_first_focus.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if _sub_screen_open:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	Settings.save()
	closed.emit()
	queue_free()


func _open_remap(opener: Button) -> void:
	_sub_screen_open = true
	_root.visible = false
	var remap := RemapScreen.new()
	remap.closed.connect(func() -> void:
		_sub_screen_open = false
		_root.visible = true
		opener.grab_focus())
	add_child(remap)


func _add_row(parent: Control, label: String, value_names: Variant, current: int) -> OptionCycler:
	var row := OptionCycler.new().setup(label, PackedStringArray(value_names), maxi(current, 0))
	parent.add_child(row)
	return row


func _commit() -> void:
	Settings.apply()
	Settings.save()


func _refresh_resolution_label() -> void:
	var windowed := Settings.window_mode == "windowed"
	_resolution_row.label_text = "Resolución" if windowed else "Resolución (solo en ventana)"
	_resolution_row.set_index(_resolution_row.index)


func _percent_names(values: Array[float]) -> PackedStringArray:
	var names: PackedStringArray = []
	for value in values:
		names.append("%d %%" % roundi(value * 100.0))
	return names


func _closest_index(options: Array[float], value: float) -> int:
	var best := 0
	for i in options.size():
		if absf(options[i] - value) < absf(options[best] - value):
			best = i
	return best

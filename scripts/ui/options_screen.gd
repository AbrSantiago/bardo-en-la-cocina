class_name OptionsScreen
extends CanvasLayer
## Pantalla de opciones (video y audio). Se abre arriba de cualquier menú,
## guarda y aplica cada cambio al instante, y emite `closed` al volver.

signal closed

var _first_focus: Control
var _resolution_row: OptionCycler
var _resolutions: Array[Vector2i] = []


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
	column.add_theme_constant_override("separation", 8)
	center.add_child(column)

	column.add_child(UiTheme.make_label("Opciones", 48))
	column.add_child(UiTheme.make_label("Video", 24, HORIZONTAL_ALIGNMENT_LEFT))

	# Modo de ventana
	var mode_row := _add_row(column, "Modo de ventana", Settings.WINDOW_MODE_NAMES,
			Settings.WINDOW_MODES.find(Settings.window_mode))
	mode_row.value_changed.connect(func(i: int) -> void:
		Settings.window_mode = Settings.WINDOW_MODES[i]
		_refresh_resolution_label()
		_commit())
	_first_focus = mode_row

	# Resolución (solo aplica en ventana)
	_resolutions = Settings.available_resolutions()
	var res_names: PackedStringArray = []
	for res in _resolutions:
		res_names.append("%d × %d" % [res.x, res.y])
	_resolution_row = _add_row(column, "Resolución", res_names, _resolutions.find(Settings.resolution))
	_resolution_row.value_changed.connect(func(i: int) -> void:
		Settings.resolution = _resolutions[i]
		_commit())
	_refresh_resolution_label()

	# VSync
	var vsync_row := _add_row(column, "VSync", Settings.VSYNC_NAMES,
			Settings.VSYNC_MODES.find(Settings.vsync))
	vsync_row.value_changed.connect(func(i: int) -> void:
		Settings.vsync = Settings.VSYNC_MODES[i]
		_commit())

	# Tope de FPS
	var fps_names: PackedStringArray = []
	for limit in Settings.FPS_LIMITS:
		fps_names.append("Sin límite" if limit == 0 else str(limit))
	var fps_index := maxi(Settings.FPS_LIMITS.find(Settings.fps_limit), 0)
	var fps_row := _add_row(column, "Tope de FPS", fps_names, fps_index)
	fps_row.value_changed.connect(func(i: int) -> void:
		Settings.fps_limit = Settings.FPS_LIMITS[i]
		_commit())

	# Contador de FPS
	var show_fps_row := _add_row(column, "Mostrar FPS", PackedStringArray(["No", "Sí"]),
			1 if Settings.show_fps else 0)
	show_fps_row.value_changed.connect(func(i: int) -> void:
		Settings.show_fps = i == 1
		_commit())

	# Antialiasing
	var msaa_row := _add_row(column, "Antialiasing (MSAA)", Settings.MSAA_NAMES, Settings.msaa)
	msaa_row.value_changed.connect(func(i: int) -> void:
		Settings.msaa = i
		_commit())

	# Escala de render 3D
	var scale_names: PackedStringArray = []
	for value in Settings.RENDER_SCALES:
		scale_names.append("%d %%" % roundi(value * 100.0))
	var scale_index := _closest_index(Settings.RENDER_SCALES, Settings.render_scale)
	var scale_row := _add_row(column, "Escala de render 3D", scale_names, scale_index)
	scale_row.value_changed.connect(func(i: int) -> void:
		Settings.render_scale = Settings.RENDER_SCALES[i]
		_commit())

	# Sombras
	var shadows_row := _add_row(column, "Sombras", PackedStringArray(["No", "Sí"]),
			1 if Settings.shadows else 0)
	shadows_row.value_changed.connect(func(i: int) -> void:
		Settings.shadows = i == 1
		_commit())

	column.add_child(UiTheme.make_label("Audio", 24, HORIZONTAL_ALIGNMENT_LEFT))

	var volume_names: PackedStringArray = []
	for step in Settings.VOLUME_STEPS + 1:
		volume_names.append("%d %%" % (step * 100 / Settings.VOLUME_STEPS))
	var volume_row := _add_row(column, "Volumen general", volume_names,
			roundi(Settings.master_volume * Settings.VOLUME_STEPS))
	volume_row.value_changed.connect(func(i: int) -> void:
		Settings.master_volume = float(i) / Settings.VOLUME_STEPS
		_commit())

	var hint := UiTheme.make_label(
			"Con VSync activada, el juego va a los Hz de tu monitor y el tope de FPS solo sirve si es más bajo.",
			16)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(680, 0)
	column.add_child(hint)

	var back_holder := CenterContainer.new()
	var back := UiTheme.make_button("Volver")
	back.pressed.connect(close)
	back_holder.add_child(back)
	column.add_child(back_holder)

	_first_focus.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	Settings.save()
	closed.emit()
	queue_free()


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


func _closest_index(options: Array[float], value: float) -> int:
	var best := 0
	for i in options.size():
		if absf(options[i] - value) < absf(options[best] - value):
			best = i
	return best

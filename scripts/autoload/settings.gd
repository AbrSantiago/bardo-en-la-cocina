extends Node
## Autoload "Settings".
##
## Opciones (video, audio, idioma, accesibilidad, controles): se guardan en
## user://settings.cfg (ConfigFile) y
## se aplican al arrancar y cada vez que se cambia algo en la pantalla de opciones.
##
## Para sumar una opción: variable + constante con los valores posibles +
## leerla/guardarla en _load()/save() + aplicarla en apply() + una fila en OptionsScreen.

const SAVE_PATH := "user://settings.cfg"

const WINDOW_MODES: Array[String] = ["windowed", "borderless", "fullscreen"]
const WINDOW_MODE_NAMES: Array[String] = ["Ventana", "Sin bordes", "Pantalla completa"]

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080),
	Vector2i(2560, 1080), Vector2i(2560, 1440), Vector2i(3440, 1440), Vector2i(3840, 2160),
]

const VSYNC_MODES: Array[String] = ["on", "off", "adaptive", "mailbox"]
const VSYNC_NAMES: Array[String] = ["Activada", "Desactivada", "Adaptativa", "Mailbox (triple buffer)"]

const FPS_LIMITS: Array[int] = [0, 30, 60, 75, 90, 120, 144, 165, 240, 360]

const MSAA_NAMES: Array[String] = ["Desactivado", "2x", "4x", "8x"]   ## índice = Viewport.MSAA

const RENDER_SCALES: Array[float] = [0.5, 0.6, 0.7, 0.8, 0.9, 1.0]

const VOLUME_STEPS := 10   ## Volumen de 0 a 100 % en pasos de 10.

const VIBRATION_LEVELS: Array[float] = [0.0, 0.25, 0.5, 0.75, 1.0]

const UI_SCALES: Array[float] = [0.75, 0.85, 1.0, 1.15, 1.3, 1.5]

# Valores actuales (con sus defaults).
var window_mode := "windowed"
var resolution := Vector2i(1280, 720)
var vsync := "on"
var fps_limit := 0          ## 0 = sin límite.
var show_fps := false
var msaa := 1               ## 0..3 (Viewport.MSAA_DISABLED .. MSAA_8X)
var render_scale := 1.0
var shadows := true
var outlines := true        ## Contorno estilo dibujo animado (post-proceso).
var ssao := true            ## Oclusión ambiental: sombritas en rincones y uniones.
var master_volume := 1.0    ## 0..1
var language := ""          ## "es" / "en"; vacío = según el sistema operativo.
var vibration := 1.0        ## Intensidad de vibración 0..1 (0 = apagada).
var ui_scale := 1.0
## Reasignación de controles: solo se guardan los cambios respecto del default.
var key_bindings := {}      ## "kb1_grab" -> [physical_keycode, location]
var joy_bindings := {}      ## "grab" -> JoyButton

var _fps_layer: CanvasLayer
var _fps_label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_fps_counter()
	_load()
	if language.is_empty():
		language = I18n.default_language()
	apply()


func _process(_delta: float) -> void:
	if show_fps:
		_fps_label.text = "%d FPS" % Engine.get_frames_per_second()


## Resoluciones de la lista que entran en la pantalla actual (+ la nativa).
func available_resolutions() -> Array[Vector2i]:
	var screen_size := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	var result: Array[Vector2i] = []
	for res in RESOLUTIONS:
		if res.x <= screen_size.x and res.y <= screen_size.y:
			result.append(res)
	if not result.has(screen_size):
		result.append(screen_size)
	if not result.has(resolution):
		result.append(resolution)
	result.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x * a.y < b.x * b.y)
	return result


func apply() -> void:
	_apply_window()
	_apply_vsync()
	Engine.max_fps = fps_limit
	var root := get_tree().root
	root.msaa_3d = msaa as Viewport.MSAA
	root.scaling_3d_scale = render_scale
	_apply_shadows()
	for node in get_tree().get_nodes_in_group("outline_overlay"):
		(node as Node3D).visible = outlines
	for node in get_tree().get_nodes_in_group("world_environment"):
		var env := (node as WorldEnvironment).environment
		if env != null:
			env.ssao_enabled = ssao
	var master := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(master, linear_to_db(maxf(master_volume, 0.0001)))
	AudioServer.set_bus_mute(master, master_volume <= 0.0)
	_fps_layer.visible = show_fps
	I18n.set_language(language)
	root.content_scale_factor = ui_scale
	if PlayerSlots.is_node_ready():
		PlayerSlots.apply_bindings()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "window_mode", window_mode)
	cfg.set_value("video", "resolution", resolution)
	cfg.set_value("video", "vsync", vsync)
	cfg.set_value("video", "fps_limit", fps_limit)
	cfg.set_value("video", "show_fps", show_fps)
	cfg.set_value("video", "msaa", msaa)
	cfg.set_value("video", "render_scale", render_scale)
	cfg.set_value("video", "shadows", shadows)
	cfg.set_value("video", "outlines", outlines)
	cfg.set_value("video", "ssao", ssao)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("general", "language", language)
	cfg.set_value("accessibility", "vibration", vibration)
	cfg.set_value("accessibility", "ui_scale", ui_scale)
	cfg.set_value("input", "keys", key_bindings)
	cfg.set_value("input", "joy", joy_bindings)
	var err := cfg.save(SAVE_PATH)
	if err != OK:
		push_warning("No se pudieron guardar las opciones: %s" % error_string(err))


## Las sombras del sol se prenden/apagan en cada nivel; los niveles llaman a esto.
func apply_to_light(light: DirectionalLight3D) -> void:
	light.shadow_enabled = shadows


# --- Internos ---------------------------------------------------------------------

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	var mode: String = cfg.get_value("video", "window_mode", window_mode)
	if WINDOW_MODES.has(mode):
		window_mode = mode
	var res: Variant = cfg.get_value("video", "resolution", resolution)
	if res is Vector2i:
		resolution = res
	var vs: String = cfg.get_value("video", "vsync", vsync)
	if VSYNC_MODES.has(vs):
		vsync = vs
	fps_limit = maxi(int(cfg.get_value("video", "fps_limit", fps_limit)), 0)
	show_fps = bool(cfg.get_value("video", "show_fps", show_fps))
	msaa = clampi(int(cfg.get_value("video", "msaa", msaa)), 0, MSAA_NAMES.size() - 1)
	render_scale = clampf(float(cfg.get_value("video", "render_scale", render_scale)), 0.25, 1.0)
	shadows = bool(cfg.get_value("video", "shadows", shadows))
	outlines = bool(cfg.get_value("video", "outlines", outlines))
	ssao = bool(cfg.get_value("video", "ssao", ssao))
	master_volume = clampf(float(cfg.get_value("audio", "master_volume", master_volume)), 0.0, 1.0)
	var lang: String = cfg.get_value("general", "language", language)
	if I18n.LANGUAGES.has(lang):
		language = lang
	vibration = clampf(float(cfg.get_value("accessibility", "vibration", vibration)), 0.0, 1.0)
	ui_scale = clampf(float(cfg.get_value("accessibility", "ui_scale", ui_scale)), 0.5, 2.0)
	var keys: Variant = cfg.get_value("input", "keys", {})
	if keys is Dictionary:
		key_bindings = keys
	var joy: Variant = cfg.get_value("input", "joy", {})
	if joy is Dictionary:
		joy_bindings = joy


func _apply_window() -> void:
	match window_mode:
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		"borderless":
			# En Godot 4, WINDOW_MODE_FULLSCREEN es "pantalla completa sin bordes".
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_size(resolution)
			_center_window()


func _center_window() -> void:
	var screen := DisplayServer.window_get_current_screen()
	var screen_pos := DisplayServer.screen_get_position(screen)
	var screen_size := DisplayServer.screen_get_size(screen)
	var window_size := DisplayServer.window_get_size()
	DisplayServer.window_set_position(screen_pos + (screen_size - window_size) / 2)


func _apply_vsync() -> void:
	match vsync:
		"off":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		"adaptive":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ADAPTIVE)
		"mailbox":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_MAILBOX)
		_:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)


func _apply_shadows() -> void:
	for node in get_tree().get_nodes_in_group("sun_lights"):
		if node is DirectionalLight3D:
			apply_to_light(node as DirectionalLight3D)


func _build_fps_counter() -> void:
	_fps_layer = CanvasLayer.new()
	_fps_layer.layer = 100
	_fps_layer.visible = false
	add_child(_fps_layer)
	_fps_label = Label.new()
	_fps_label.anchor_top = 1.0
	_fps_label.anchor_bottom = 1.0
	_fps_label.offset_left = 12
	_fps_label.offset_top = -36
	_fps_label.add_theme_font_size_override("font_size", 18)
	_fps_label.add_theme_constant_override("outline_size", 6)
	_fps_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_fps_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	_fps_layer.add_child(_fps_label)


## Vuelve todos los controles a su asignación de fábrica.
func reset_bindings() -> void:
	key_bindings.clear()
	joy_bindings.clear()

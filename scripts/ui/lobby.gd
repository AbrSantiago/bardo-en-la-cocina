class_name Lobby
extends Control
## Lobby: antes de elegir nivel, cada jugador se suma y elige cocinero y color
## con SU propio control (no con el foco de la UI):
##   izquierda/derecha = color · arriba/abajo = cocinero · agarrar = listo · dash = no listo
## Cuando todos los sumados están listos, se pasa a la selección de nivel.
## Esc / Options vuelve al menú principal.

const MAX_CARDS := 4
const STICK_THRESHOLD := 0.5
const REPEAT_DELAY := 0.35
const REPEAT_RATE := 0.15
const START_DELAY := 1.0

var _cards: Array[Dictionary] = []
var _ready_flags: Array[bool] = [false, false, false, false]
var _prev_dir: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO, Vector2i.ZERO]
var _repeat: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _start_timer := -1.0
var _status: Label
var _time := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var screen := UiTheme.build_screen(self, "Cocineros")
	var content: VBoxContainer = screen["content"]
	var footer: HBoxContainer = screen["footer"]

	var help := UiTheme.make_label(
			"Cada uno con su control: izquierda/derecha cambia el color, arriba/abajo el cocinero, agarrar = listo, dash = no listo.",
			18)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size = Vector2(1000, 0)
	content.add_child(help)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	content.add_child(row)
	for i in MAX_CARDS:
		_cards.append(_make_card(row, i))

	_status = UiTheme.make_label("", 24)
	_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	content.add_child(_status)

	# Botones solo para mouse: con foco robarían la tecla "agarrar" (Espacio = aceptar).
	var back := UiTheme.make_button("Volver (Esc / Options)", Vector2(340, 56))
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(Game.go_to_menu)
	footer.add_child(back)

	PlayerSlots.player_joined.connect(func(_slot: int) -> void: _refresh_all())
	_refresh_all()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_all()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		Game.go_to_menu()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time += delta
	for i in MAX_CARDS:
		var model: ChefModel = _cards[i]["model"]
		model.rotation.y = PI + sin(_time * 1.2 + i) * 0.6


func _physics_process(delta: float) -> void:
	var count: int = PlayerSlots.player_count()
	for slot in count:
		_handle_player(slot, delta)

	var all_ready := count > 0
	for slot in count:
		all_ready = all_ready and _ready_flags[slot]
	if all_ready:
		if _start_timer < 0.0:
			_start_timer = START_DELAY
		_start_timer -= delta
		if _start_timer <= 0.0:
			Game.go_to_level_select()
			return
	else:
		_start_timer = -1.0
	_update_status(count, all_ready)


func _handle_player(slot: int, delta: float) -> void:
	var inp: SlotInput = PlayerSlots.get_input(slot)
	if inp.grab_pressed:
		_ready_flags[slot] = not _ready_flags[slot]
		PlayerSlots.rumble(slot, 0.3, 0.0, 0.08)
		_refresh_card(slot)
		if _ready_flags[slot]:
			(_cards[slot]["animator"] as ChefAnimator).pulse("hop")
	if inp.dash_pressed and _ready_flags[slot]:
		_ready_flags[slot] = false
		_refresh_card(slot)
	if _ready_flags[slot]:
		return  # listo: no cambia más hasta que se baje

	var dir := Vector2i.ZERO
	if absf(inp.move.x) >= STICK_THRESHOLD and absf(inp.move.x) >= absf(inp.move.y):
		dir.x = int(signf(inp.move.x))
	elif absf(inp.move.y) >= STICK_THRESHOLD:
		dir.y = int(signf(inp.move.y))

	var fire := false
	if dir != _prev_dir[slot]:
		_prev_dir[slot] = dir
		_repeat[slot] = REPEAT_DELAY
		fire = dir != Vector2i.ZERO
	elif dir != Vector2i.ZERO:
		_repeat[slot] -= delta
		if _repeat[slot] <= 0.0:
			_repeat[slot] = REPEAT_RATE
			fire = true
	if not fire:
		return
	if dir.x != 0:
		PlayerSlots.cycle_color(slot, dir.x)
	else:
		PlayerSlots.cycle_style(slot, dir.y)
	_refresh_card(slot)
	(_cards[slot]["animator"] as ChefAnimator).pulse("grab")


func _update_status(count: int, all_ready: bool) -> void:
	if count == 0:
		_status.text = PlayerSlots.join_hint()
	elif all_ready:
		_status.text = I18n.t("¡A cocinar!")
	else:
		var ready_count := 0
		for slot in count:
			if _ready_flags[slot]:
				ready_count += 1
		_status.text = I18n.t("Listos: %d/%d · se sigue cuando estén todos") % [ready_count, count]


# --- Tarjetas --------------------------------------------------------------------

func _make_card(parent: Control, index: int) -> Dictionary:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(250, 0)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	var title := UiTheme.make_label("", 24)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(title)

	# Vista previa 3D del cocinero (mundo propio, fondo transparente).
	var view_container := SubViewportContainer.new()
	view_container.custom_minimum_size = Vector2(230, 210)
	view_container.stretch = true
	box.add_child(view_container)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	view_container.add_child(viewport)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 25, 0)
	viewport.add_child(light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.7
	viewport.add_child(env)
	var model := ChefModel.create(0, Color.WHITE)
	viewport.add_child(model)
	var animator := ChefAnimator.new()   # sin Chef: solo reposo y gestos
	animator.model = model
	viewport.add_child(animator)
	var camera := Camera3D.new()
	camera.fov = 35.0
	viewport.add_child(camera)
	camera.position = Vector3(0, 1.0, 3.0)
	camera.look_at(Vector3(0, 0.7, 0), Vector3.UP)

	var device := UiTheme.make_label("", 16)
	device.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(device)
	var style_label := UiTheme.make_label("", 20)
	style_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(style_label)
	var color_label := UiTheme.make_label("", 20)
	color_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(color_label)
	var status := UiTheme.make_label("", 20)
	status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(status)

	return {
		"index": index, "panel": panel, "title": title, "view": view_container, "model": model,
		"animator": animator,
		"device": device, "style": style_label, "color": color_label, "status": status,
	}


func _refresh_all() -> void:
	for i in MAX_CARDS:
		_refresh_card(i)


func _refresh_card(index: int) -> void:
	var card := _cards[index]
	var joined := index < PlayerSlots.player_count()
	var title: Label = card["title"]
	var view: Control = card["view"]
	var device: Label = card["device"]
	var style_label: Label = card["style"]
	var color_label: Label = card["color"]
	var status: Label = card["status"]
	var panel: PanelContainer = card["panel"]

	title.text = I18n.t("Jugador %d") % (index + 1)
	view.visible = joined
	style_label.visible = joined
	color_label.visible = joined
	if not joined:
		device.text = I18n.t("Libre")
		status.text = I18n.t("Apretá agarrar para sumarte")
		status.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
		panel.modulate = Color(1, 1, 1, 0.6)
		return

	panel.modulate = Color.WHITE
	var model: ChefModel = card["model"]
	model.style_index = PlayerSlots.style_for(index)
	model.color = PlayerSlots.color_for(index)
	model.rebuild()

	device.text = PlayerSlots.device_label(index)
	var style := ChefStyles.style(PlayerSlots.style_for(index))
	style_label.text = I18n.t("Cocinero: %s") % I18n.t(style["nombre"])
	color_label.text = I18n.t("Color: %s") % I18n.t(ChefStyles.color_name(PlayerSlots.color_index_for(index)))
	color_label.add_theme_color_override("font_color", PlayerSlots.color_for(index))
	title.add_theme_color_override("font_color", PlayerSlots.color_for(index))
	if _ready_flags[index]:
		status.text = I18n.t("¡LISTO!")
		status.add_theme_color_override("font_color", Color(0.45, 0.95, 0.45))
	else:
		status.text = I18n.t("Agarrar = listo")
		status.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))

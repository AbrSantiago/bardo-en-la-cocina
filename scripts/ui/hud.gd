class_name Hud
extends CanvasLayer
## HUD: pedidos arriba a la izquierda, tiempo y puntos arriba a la derecha,
## mensajes grandes al centro (unirse, cuenta regresiva, resultados).


var level: Level

var _orders_row: HBoxContainer
var _order_bars: Array[ProgressBar] = []
var _time_label: Label
var _score_label: Label
var _center_label: Label
var _hint_label: Label
var _combo_label: Label
var _popup_label: Label      ## "+45  propina x3" que aparece al entregar y se desvanece.
var _popup_time := 0.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_orders_row = HBoxContainer.new()
	_orders_row.position = Vector2(16, 16)
	_orders_row.add_theme_constant_override("separation", 10)
	root.add_child(_orders_row)

	var top_right := VBoxContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -260
	top_right.offset_right = -16
	top_right.offset_top = 12
	root.add_child(top_right)
	_time_label = _make_label(40, HORIZONTAL_ALIGNMENT_RIGHT)
	top_right.add_child(_time_label)
	_score_label = _make_label(28, HORIZONTAL_ALIGNMENT_RIGHT)
	top_right.add_child(_score_label)
	_combo_label = _make_label(24, HORIZONTAL_ALIGNMENT_RIGHT)
	top_right.add_child(_combo_label)
	_popup_label = _make_label(30, HORIZONTAL_ALIGNMENT_RIGHT)
	_popup_label.modulate.a = 0.0
	top_right.add_child(_popup_label)

	_center_label = _make_label(52, HORIZONTAL_ALIGNMENT_CENTER)
	_center_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	root.add_child(_center_label)

	_hint_label = _make_label(20, HORIZONTAL_ALIGNMENT_CENTER)
	_hint_label.anchor_top = 1.0
	_hint_label.anchor_bottom = 1.0
	_hint_label.anchor_right = 1.0
	_hint_label.offset_top = -48
	_hint_label.offset_bottom = -16
	root.add_child(_hint_label)

	for label in [_time_label, _score_label, _center_label, _hint_label, _combo_label, _popup_label]:
		(label as Label).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # se arman traducidos
	level.order_manager.orders_changed.connect(_rebuild_orders)
	level.order_manager.delivered.connect(_on_delivered)
	_rebuild_orders()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_rebuild_orders()


func _on_delivered(points: int, _tip: int, combo: int) -> void:
	_popup_label.text = "+%d" % points
	if combo > 1:
		_popup_label.text += "  " + I18n.t("propina x%d") % combo
	_popup_time = 1.6


func _process(delta: float) -> void:
	_popup_time = maxf(_popup_time - delta, 0.0)
	_popup_label.modulate.a = clampf(_popup_time / 0.6, 0.0, 1.0)
	var om := level.order_manager
	for i in mini(_order_bars.size(), om.orders.size()):
		var order := om.orders[i]
		_order_bars[i].value = float(order["time_left"]) / float(order["time_limit"])

	_time_label.text = _format_time(level.time_left)
	_score_label.text = I18n.t("Puntos: %d") % om.score
	_combo_label.text = I18n.t("Propina x%d") % om.combo
	var combo_colors := [Color(0.8, 0.8, 0.8), Color(0.6, 0.9, 1.0), Color(0.5, 1.0, 0.5),
			Color(1.0, 0.85, 0.3), Color(1.0, 0.5, 0.3)]
	_combo_label.add_theme_color_override("font_color", combo_colors[clampi(om.combo, 0, 4)])
	var join_hint: String = PlayerSlots.join_hint()
	var pause_hint := I18n.t("Pausa: Esc · Menu / Options")

	var can_join := PlayerSlots.player_count() < PlayerSlots.MAX_PLAYERS
	match level.state:
		Level.State.WAITING:
			_center_label.text = "Bardo en la Cocina\n" + I18n.t(level.level_data.display_name)
			_hint_label.text = join_hint
		Level.State.COUNTDOWN:
			_center_label.text = str(ceili(level.countdown))
			_hint_label.text = join_hint if can_join else ""
		Level.State.PLAYING:
			_center_label.text = ""
			_hint_label.text = (join_hint + "   ·   " if can_join else "") + pause_hint
		Level.State.FINISHED:
			_center_label.text = ""  # los resultados los muestra el PauseMenu
			_hint_label.text = ""


func _rebuild_orders() -> void:
	for child in _orders_row.get_children():
		_orders_row.remove_child(child)
		child.queue_free()
	_order_bars.clear()

	for order in level.order_manager.orders:
		var recipe_id: String = order["recipe_id"]
		var panel := PanelContainer.new()
		var box := VBoxContainer.new()
		panel.add_child(box)

		var title := _make_label(20, HORIZONTAL_ALIGNMENT_LEFT)
		title.text = Recipes.display_name(recipe_id)
		box.add_child(title)

		var ingredients := _make_label(14, HORIZONTAL_ALIGNMENT_LEFT)
		ingredients.text = Recipes.ingredients_text(recipe_id)
		box.add_child(ingredients)

		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.custom_minimum_size = Vector2(180, 10)
		box.add_child(bar)
		_order_bars.append(bar)

		_orders_row.add_child(panel)


func _make_label(font_size: int, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _format_time(seconds: float) -> String:
	var total := ceili(seconds)
	return "%d:%02d" % [total / 60, total % 60]

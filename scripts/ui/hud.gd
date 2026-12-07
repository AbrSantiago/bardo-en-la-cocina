class_name Hud
extends CanvasLayer
## HUD: pedidos arriba a la izquierda, tiempo y puntos arriba a la derecha,
## mensajes grandes al centro (unirse, cuenta regresiva, resultados).

const JOIN_HINT := "Para sumarte: Espacio (teclado izq.)  ·  Ctrl der. (teclado der.)  ·  A (joystick)"

var level: Level

var _orders_row: HBoxContainer
var _order_bars: Array[ProgressBar] = []
var _time_label: Label
var _score_label: Label
var _center_label: Label
var _hint_label: Label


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

	level.order_manager.orders_changed.connect(_rebuild_orders)
	_rebuild_orders()


func _process(_delta: float) -> void:
	var om := level.order_manager
	for i in mini(_order_bars.size(), om.orders.size()):
		var order := om.orders[i]
		_order_bars[i].value = float(order["time_left"]) / float(order["time_limit"])

	_time_label.text = _format_time(level.time_left)
	_score_label.text = "Puntos: %d" % om.score

	var can_join := PlayerSlots.player_count() < PlayerSlots.MAX_PLAYERS
	match level.state:
		Level.State.WAITING:
			_center_label.text = "Bardo en la Cocina\n" + level.level_data.display_name
			_hint_label.text = JOIN_HINT
		Level.State.COUNTDOWN:
			_center_label.text = str(ceili(level.countdown))
			_hint_label.text = JOIN_HINT if can_join else ""
		Level.State.PLAYING:
			_center_label.text = ""
			_hint_label.text = JOIN_HINT if can_join else ""
		Level.State.FINISHED:
			_center_label.text = _results_text()
			_hint_label.text = "Agarrar para jugar de nuevo"


func _results_text() -> String:
	var r := level.result
	var stars: int = r.get("stars", 0)
	var text := "¡Terminó el turno!\n"
	text += "%s   (%d/4)\n" % ["★".repeat(stars) + "☆".repeat(4 - stars), stars]
	text += "%d puntos" % int(r.get("score", 0))
	if r.get("new_best", false):
		text += "  ·  ¡RÉCORD!"
	else:
		text += "  ·  Récord: %d" % int(r.get("best", 0))
	text += "\nEntregados: %d   Perdidos: %d" % [int(r.get("delivered", 0)), int(r.get("failed", 0))]
	return text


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

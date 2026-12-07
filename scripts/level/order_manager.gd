class_name OrderManager
extends Node
## Pedidos: aparecen cada tanto, vencen si no se entregan a tiempo y suman
## puntos + propina. Corre solo en el host.
##
## Combo de propinas (como Overcooked 2):
##   - La propina base depende de qué tan rápido se entregó (0..MAX_TIP).
##   - Entregar el pedido MÁS VIEJO (el primero de la fila) multiplica la propina
##     por el combo actual y lo sube (x1 -> x2 -> x3 -> x4 tope).
##   - Entregar uno fuera de orden o dejar vencer un pedido corta el combo a x1.

signal orders_changed
signal delivered(points: int, tip: int, combo: int)
signal combo_changed(combo: int)

const FAIL_PENALTY := 10
const MAX_TIP := 8
const MAX_COMBO := 4

var data: LevelData
var orders: Array[Dictionary] = []   ## {recipe_id, time_left, time_limit}
var score := 0
var delivered_count := 0
var failed_count := 0
var running := false
var combo := 1
var best_combo := 1

var _spawn_timer := 0.0


func _ready() -> void:
	add_to_group("order_manager")


func start() -> void:
	running = true
	_add_order()
	_spawn_timer = data.order_interval_sec * 0.5


func stop() -> void:
	running = false


func _physics_process(delta: float) -> void:
	if not running or not multiplayer.is_server():
		return
	var changed := false

	for order in orders:
		order["time_left"] = float(order["time_left"]) - delta
	for i in range(orders.size() - 1, -1, -1):
		if float(orders[i]["time_left"]) <= 0.0:
			orders.remove_at(i)
			score = maxi(score - FAIL_PENALTY, 0)
			failed_count += 1
			changed = true
			_set_combo(1)

	_spawn_timer -= delta
	if orders.is_empty() or (_spawn_timer <= 0.0 and orders.size() < data.max_orders):
		_add_order()
		changed = true

	if changed:
		orders_changed.emit()


## Intenta entregar un plato. Prioriza el pedido más viejo que coincida.
func try_deliver(contents: Array[String]) -> bool:
	if not running:
		return false
	for i in orders.size():
		var order := orders[i]
		var recipe_id: String = order["recipe_id"]
		if Recipes.matches(recipe_id, contents):
			var remaining := float(order["time_left"]) / float(order["time_limit"])
			var in_order := i == 0
			var applied_combo := combo if in_order else 1
			best_combo = maxi(best_combo, applied_combo)
			var tip := int(round(remaining * MAX_TIP)) * applied_combo
			var points := Recipes.points(recipe_id) + tip
			score += points
			delivered_count += 1
			orders.remove_at(i)
			_set_combo(mini(combo + 1, MAX_COMBO) if in_order else 1)
			delivered.emit(points, tip, applied_combo)
			orders_changed.emit()
			return true
	return false


func _add_order() -> void:
	_spawn_timer = data.order_interval_sec
	if data.recipe_ids.is_empty():
		return
	var recipe_id := data.recipe_ids[randi() % data.recipe_ids.size()]
	orders.append({
		"recipe_id": recipe_id,
		"time_left": data.order_time_limit_sec,
		"time_limit": data.order_time_limit_sec,
	})


func _set_combo(value: int) -> void:
	if value == combo:
		return
	combo = value
	combo_changed.emit(combo)

class_name CookingVessel
extends Item
## Base de ollas y sartenes. Se cocina solo arriba de una hornalla (Stove.heat).
##
## Ciclo: vacío -> cocinando (barra verde) -> listo -> pasándose (barra roja
## titilando) -> QUEMADO (prende fuego la hornalla). Lo quemado se tira al tacho.

const OVERCOOK_TIME := 8.0   ## Segundos desde "listo" hasta "quemado".
const WARNING_FROM := 0.35   ## A partir de qué parte del pasado de cocción titila en rojo.
const BURNT_COLOR := Color(0.08, 0.06, 0.05)

var contents: Array[String] = []   ## ids de ingredientes adentro.
var progress := 0.0                ## Cocción 0..1.
var overcook := 0.0                ## Pasado de cocción 0..1 (1 = quemado).
var burnt := false

var _content_mesh: MeshInstance3D
var _content_mat: StandardMaterial3D
var _bar: ProgressBar3D
var _blink := 0.0


# --- Para sobreescribir ----------------------------------------------------------

func cook_time() -> float:
	return 8.0


func max_items() -> int:
	return 3


func accepts_ingredient(_ingredient: Ingredient) -> bool:
	return false


## Claves de contenido que pasan al plato al servir.
func result_keys() -> Array[String]:
	return []


func _build_vessel_mesh() -> void:
	pass


func _content_color() -> Color:
	return Color.WHITE


func _update_content_mesh() -> void:
	pass


func _make_replacement() -> CookingVessel:
	return null


# --- API -------------------------------------------------------------------------

func add_ingredient(ingredient: Ingredient) -> bool:
	if burnt or not is_instance_valid(ingredient) or ingredient.is_queued_for_deletion():
		return false
	if contents.size() >= max_items() or not accepts_ingredient(ingredient):
		return false
	var before := contents.size()
	contents.append(ingredient.ingredient_id)
	ingredient.queue_free()
	# Agregar más cosas a algo que ya se estaba cocinando lo "enfría" un poco.
	if before > 0:
		progress = progress * before / float(contents.size())
	overcook = 0.0
	_refresh()
	return true


## Lo llama la hornalla cada frame de física. Devuelve true si se acaba de quemar.
func heat(delta: float) -> bool:
	if contents.is_empty() or burnt:
		return false
	if progress < 1.0:
		progress = minf(progress + delta / cook_time(), 1.0)
	else:
		overcook += delta / OVERCOOK_TIME
		if overcook >= 1.0:
			burnt = true
			_refresh()
			return true
	_refresh()
	return false


func is_done() -> bool:
	return not contents.is_empty() and progress >= 1.0 and not burnt


func empty_contents() -> void:
	contents.clear()
	progress = 0.0
	overcook = 0.0
	burnt = false
	_refresh()


# --- Internos --------------------------------------------------------------------

func _build_visual() -> void:
	_build_vessel_mesh()
	_content_mesh = MeshInstance3D.new()
	_content_mat = Item.make_mat(Color.WHITE)
	_content_mesh.material_override = _content_mat
	add_child(_content_mesh)
	_bar = ProgressBar3D.new()
	_bar.position = Vector3(0, 0.55, 0)
	_bar.top_level = false
	add_child(_bar)
	_refresh()


func _process(delta: float) -> void:
	if _bar == null:
		return
	_blink += delta
	var cooking := not contents.is_empty() and not burnt and progress > 0.0 and progress < 1.0
	var done := is_done() and overcook < WARNING_FROM
	var warning := is_done() and overcook >= WARNING_FROM
	_bar.visible = cooking or done or (warning and fmod(_blink, 0.4) < 0.25)
	if cooking:
		_bar.set_progress(progress)
	elif done:
		_bar.set_progress(1.0, Color(0.3, 0.75, 1.0))  # listo: barra llena celeste
	elif warning:
		_bar.set_progress(overcook, Color(1.0, 0.2, 0.15))


func _refresh() -> void:
	if _content_mesh == null:
		return
	_content_mesh.visible = not contents.is_empty()
	if contents.is_empty():
		return
	_content_mat.albedo_color = BURNT_COLOR if burnt else _content_color()
	_update_content_mesh()


func _on_fell() -> void:
	if is_instance_valid(home):
		var replacement := _make_replacement()
		if replacement != null:
			replacement.home = home
			home.queue_respawn(replacement)
	queue_free()

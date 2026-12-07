class_name KitchenDecor
extends RefCounted
## Decorado de la cocina alrededor de la grilla jugable: paredes del fondo y de los
## costados, campanas sobre las hornallas, alacenas y estantes, heladera y bacha en
## las esquinas. Todo es visual (sin colisión): lo que se tire hacia afuera sigue
## cayendo del nivel y reaparece como siempre.
##
## Modelos: KayKit Restaurant Bits (CC0) vía ModelLib. Si faltan, no se agrega nada.

const WALL_THICK := 0.125   # media pared (wall_half mide 0,25 m de espesor con la escala)
const MARGIN := 1           # columnas decorativas a cada lado de la grilla


static func build(parent: Node3D, rows: Array[String], width: int, height: int, cell: float) -> void:
	if rows.is_empty() or not ModelLib.exists("wall_half"):
		return
	var left := -width / 2.0 * cell
	var right := width / 2.0 * cell
	var top_z := (0 - (height - 1) / 2.0) * cell          # centro de la fila de arriba
	var wall_z := top_z - cell / 2.0 - WALL_THICK

	# Piso del margen (solo visual).
	for z in height:
		var row_z := (z - (height - 1) / 2.0) * cell
		for m in MARGIN:
			_floor(parent, Vector3(left - (m + 0.5) * cell, 0, row_z))
			_floor(parent, Vector3(right + (m + 0.5) * cell, 0, row_z))

	# Pared del fondo: cubre la grilla y los márgenes.
	var first := -MARGIN
	var last := width - 1 + MARGIN
	for x in range(first, last + 1):
		var cx := (x - (width - 1) / 2.0) * cell
		var wall := ModelLib.instance("wall_half")
		wall.position = Vector3(cx - cell / 2.0, 0, wall_z)
		parent.add_child(wall)
		var top_cell := rows[0][x] if x >= 0 and x < rows[0].length() else " "
		_wall_decor(parent, top_cell, x, Vector3(cx, 0, wall_z + WALL_THICK))

	# Paredes de los costados (wall_half rotada 90°: su eje X pasa a ir hacia -Z).
	var side_left := left - MARGIN * cell - WALL_THICK
	var side_right := right + MARGIN * cell + WALL_THICK
	for z in height:
		var row_z := (z - (height - 1) / 2.0) * cell
		for side_x in [side_left, side_right]:
			var side := ModelLib.instance("wall_half")
			side.rotation.y = PI / 2.0
			side.position = Vector3(side_x, 0, row_z + cell / 2.0)
			parent.add_child(side)

	# Columnas en las esquinas del fondo.
	for corner_x in [side_left, side_right]:
		var pillar := ModelLib.instance("pillar_A")
		if pillar != null:
			pillar.position = Vector3(corner_x, 0, wall_z)
			parent.add_child(pillar)

	# Esquinas del fondo: heladera a la izquierda, bacha a la derecha; una mesada
	# decorada debajo de cada una, mirando hacia la cocina.
	var lx := left - cell / 2.0
	var rx := right + cell / 2.0
	_prop(parent, "fridge_A_decorated", Vector3(lx, 0, top_z), 0.0)
	_prop(parent, "kitchencounter_sink_backsplash", Vector3(rx, 0, top_z), 0.0)
	if height > 3:
		_prop(parent, "kitchencounter_straight_A_decorated", Vector3(lx, 0, top_z + cell), PI / 2.0)
		_prop(parent, "kitchencounter_straight_A_decorated", Vector3(rx, 0, top_z + cell), -PI / 2.0)


## Lo que va colgado en la pared detrás de cada columna de la fila de arriba.
static func _wall_decor(parent: Node3D, top_cell: String, x: int, at: Vector3) -> void:
	match top_cell:
		"H", "J":
			# Campana: un poco más alta y menos profunda para no tapar la hornalla.
			var hood := ModelLib.instance("extractorhood")
			if hood != null:
				hood.scale.z *= 0.7
				hood.position = at + Vector3(0, 0.25, 0)
				parent.add_child(hood)
		"C", "P", "F", "E", "R":
			# Alacenas en columnas alternadas; en las otras, un estante con frascos.
			if x % 2 == 0:
				_prop(parent, "kitchencabinet_half", at + Vector3(0, -0.15, 0), 0.0)
			elif x % 4 == 1:
				_prop(parent, "shelf_papertowel_decorated", at + Vector3(0, 1.3, 0), 0.0)
		" ":
			if x < 0:
				return  # la esquina izquierda ya tiene la heladera
			_prop(parent, "shelf_papertowel_decorated", at + Vector3(0, 1.3, 0), 0.0)


static func _prop(parent: Node3D, model_name: String, pos: Vector3, rot_y: float) -> void:
	var node := ModelLib.instance(model_name)
	if node == null:
		return
	node.rotation.y = rot_y
	node.position = pos
	parent.add_child(node)


static func _floor(parent: Node3D, pos: Vector3) -> void:
	var tile := ModelLib.instance("floor_kitchen_small")
	if tile == null:
		return
	tile.position = pos + Vector3(0, -0.25, 0)
	parent.add_child(tile)

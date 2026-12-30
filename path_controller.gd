extends Node2D

@export var max_steps := 6
@export var step_time := 0.18
@export var tile_offset := Vector2(0, 11)  # same shift as the border node

var layer: TileMapLayer
var cells := {}  # character -> the cell it stands on
var selected: Node2D
var path: Array[Vector2i] = []
var dragging := false
var moving := false

func _ready() -> void:
	layer = get_parent() as TileMapLayer
	z_index = 2 
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat

	#snap to closest tile
	for child in get_children():
		if child is Node2D:
			var best = null
			for cell in layer.get_used_cells():
				if cell in cells.values():
					continue
				if best == null or center(cell).distance_to(child.position) < center(best).distance_to(child.position):
					best = cell
			if best != null:
				cells[child] = best
				child.position = center(best)

func center(cell: Vector2i) -> Vector2:
	return layer.map_to_local(cell) + tile_offset

func mouse_cell() -> Vector2i:
	return layer.local_to_map(get_local_mouse_position() - tile_offset)

func walkable(cell: Vector2i) -> bool:
	if layer.get_cell_source_id(cell) == -1:
		return false
	for character in cells:
		if character != selected and cells[character] == cell:
			return false
	return true

func search(start: Vector2i, steps: int) -> Dictionary:
	var came_from := {start: start}
	var frontier: Array[Vector2i] = [start]
	for i in steps:
		var next: Array[Vector2i] = []
		for cell in frontier:
			for n in layer.get_surrounding_cells(cell):  # the 4 diagonal neighbors
				if not came_from.has(n) and not path.has(n) and walkable(n):
					came_from[n] = cell
					next.append(n)
		frontier = next
	return came_from

func _unhandled_input(event: InputEvent) -> void:
	if moving:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for character in cells:
				if cells[character] == mouse_cell():
					selected = character
					path = [cells[character]]
					dragging = true
		elif dragging:
			dragging = false
			walk()
		queue_redraw()
	elif event is InputEventMouseMotion and dragging:
		extend_path(mouse_cell())

func extend_path(target: Vector2i) -> void:
	if path.has(target):
		path.resize(path.find(target) + 1)  # dragging back undoes steps
	else:
		var came_from := search(path.back(), max_steps - (path.size() - 1))
		if came_from.has(target):
			var piece: Array[Vector2i] = []
			var cell := target
			while cell != path.back():
				piece.push_front(cell)
				cell = came_from[cell]
			path.append_array(piece)
	queue_redraw()

func walk() -> void:
	moving = true
	while path.size() > 1:
		var tween := create_tween()
		tween.tween_property(selected, "position", center(path[1]), step_time)
		await tween.finished
		cells[selected] = path[1]
		path.pop_front()
	path.clear()
	moving = false
	queue_redraw()

func _process(_delta: float) -> void:
	if moving:
		queue_redraw()

func _draw() -> void:
	if path.is_empty():
		return

	if dragging:
		var half := Vector2(layer.tile_set.tile_size) / 2.0
		var next_steps := layer.get_surrounding_cells(path.back())
		var reach := search(path.back(), max_steps - (path.size() - 1))
		for cell in reach:
			if cell == path.back():
				continue
			var c := center(cell)
			var diamond := PackedVector2Array([c + Vector2(0, -half.y), c + Vector2(half.x, 0),
					c + Vector2(0, half.y), c + Vector2(-half.x, 0)])
			draw_colored_polygon(diamond, Color(1, 1, 1, 0.3 if cell in next_steps else 0.12))

	#trail
	var points := PackedVector2Array([selected.position if moving else center(path[0])])
	for i in range(1, path.size()):
		points.append(center(path[i]))
	if points.size() > 1:
		draw_polyline(points, Color(1, 1, 1, 0.12), 7.0)
		draw_polyline(points, Color(1, 1, 1, 0.25), 4.0)
		draw_polyline(points, Color(1, 1, 1, 0.9), 1.5)

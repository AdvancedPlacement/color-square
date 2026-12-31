extends Node2D

#make this a variable, different classes should have diff reach
@export var step_time := 0.18
@export var tile_offset := Vector2(0, 11)  # same shift as the border node

var layer: TileMapLayer
var cells := {}  #character -> the cell it stands on
var selected: Character
var path: Array[Vector2i] = []
var dragging := false
var moving := false

func _ready() -> void:
	layer = get_parent() as TileMapLayer
	z_index = 2 #might want to make this 3 if it's weird not seeing through characters, which are at z = 2

	#snap to closest tile
	for child in get_children():
		if child is Character:
			child.board = self
			child.died.connect(_on_died)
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

func character_at(cell: Vector2i) -> Character:
	for character in cells:
		if cells[character] == cell:
			return character
	return null

func _on_died(character: Character) -> void:
	cells.erase(character)
	if selected == character:
		selected = null
		path.clear()
		dragging = false
	character.queue_free()
	queue_redraw()

func color_of(cell: Vector2i) -> Vector2i:
	return layer.get_cell_atlas_coords(cell)

func neighbors(cell: Vector2i) -> Array[Vector2i]:
	var size := Vector2(layer.tile_set.tile_size)
	var half := size / 2.0
	var result: Array[Vector2i] = []
	for offset in [Vector2(half.x, half.y), Vector2(-half.x, half.y), Vector2(half.x, -half.y), Vector2(-half.x, -half.y),
			Vector2(size.x, 0), Vector2(-size.x, 0), Vector2(0, size.y), Vector2(0, -size.y)]:
		result.append(layer.local_to_map(layer.map_to_local(cell) + offset))
	return result

func diamond(cell: Vector2i) -> PackedVector2Array:
	var c := center(cell)
	var half := Vector2(layer.tile_set.tile_size) / 2.0
	return PackedVector2Array([c + Vector2(0, -half.y), c + Vector2(half.x, 0),
			c + Vector2(0, half.y), c + Vector2(-half.x, 0)])

func walkable(cell: Vector2i) -> bool:
	if layer.get_cell_source_id(cell) == -1:
		return false
	for character in cells:
		if character != selected and cells[character] == cell:
			return false
	return true

func search(start: Vector2i) -> Dictionary:
	var came_from := {start: start}
	var frontier: Array[Vector2i] = [start]
	while not frontier.is_empty():
		var next: Array[Vector2i] = []
		for cell in frontier:
			for n in neighbors(cell):  #he 4 diagonal neighbors
				if came_from.has(n) or path.has(n) or not walkable(n):
					continue
				if cell != path[0] and color_of(n) != color_of(cell):
					continue
				came_from[n] = cell
				next.append(n)
		frontier = next
	return came_from

func _unhandled_input(event: InputEvent) -> void:
	if moving:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var clicked := character_at(mouse_cell())
			if clicked:
				selected = clicked
				path = [cells[clicked]]
				dragging = true
		elif dragging:
			dragging = false
			walk()
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if selected and not dragging:
			selected.use_ability(mouse_cell())
	elif event is InputEventMouseMotion and dragging:
		var cell := mouse_cell()
		var off := (get_local_mouse_position() - center(cell)).abs() / (Vector2(layer.tile_set.tile_size) / 2.0)
		if off.x + off.y < 0.7:
			extend_path(cell)

func extend_path(target: Vector2i) -> void:
	if path.has(target):
		path.resize(path.find(target) + 1)  #dragging back undoes steps
	else:
		var came_from := search(path.back())
		if came_from.has(target):
			var piece: Array[Vector2i] = []
			var cell := target
			while cell != path.back():
				piece.push_front(cell)
				cell = came_from[cell]
			path.append_array(piece)
	queue_redraw()

func refresh_tiles(walked: Array[Vector2i]) -> void:
	for cell in walked:
		var colors := [0, 1, 2, 3]
		colors.erase(color_of(cell).x)
		layer.set_cell(cell, layer.get_cell_source_id(cell), Vector2i(colors.pick_random(), 0))

func walk() -> void:
	moving = true
	var walked := path.slice(1)
	if not walked.is_empty():
		selected.start_turn()
	while path.size() > 1:
		var tween := create_tween()
		tween.tween_property(selected, "position", center(path[1]), step_time)
		await tween.finished
		cells[selected] = path[1]
		path.pop_front()
	if not walked.is_empty():
		selected._after_move(walked)
	refresh_tiles(walked)
	path.clear()
	moving = false
	queue_redraw()

func _process(_delta: float) -> void:
	if moving:
		queue_redraw()

func cell_distance(a: Vector2i, b: Vector2i) -> int:
	var d := (center(a) - center(b)) / (Vector2(layer.tile_set.tile_size) / 2.0)
	return roundi(maxf(absf(d.x), absf(d.y)))

func characters_within(middle: Vector2i, radius: int) -> Array[Character]:
	var found: Array[Character] = []
	for character in cells:
		if cell_distance(middle, cells[character]) <= radius:
			found.append(character)
	return found

func _draw() -> void:
	if path.is_empty():
		return

	if dragging:
		var reach := search(path.back())
		for cell in layer.get_used_cells():
			if cell == path[0]:
				continue
			var lit := reach.has(cell) or path.has(cell)
			draw_colored_polygon(diamond(cell), Color(1, 1, 1, 0.25) if lit else Color(0.02, 0.0, 0.08, 0.65))

	#trail
	var points := PackedVector2Array([selected.position if moving else center(path[0])])
	for i in range(1, path.size()):
		points.append(center(path[i]))
	if points.size() > 1:
		draw_polyline(points, Color(1, 1, 1, 0.12), 7.0)
		draw_polyline(points, Color(1, 1, 1, 0.25), 4.0)
		draw_polyline(points, Color(1, 1, 1, 0.9), 1.5)

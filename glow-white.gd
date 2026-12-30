@tool
extends Node2D
## Glowing borders for an isometric TileMapLayer. Add as a child of that layer.

@export_range(0.0, 2.0) var intensity := 1.0
@export var pulse := true
@export_range(0.0, 10.0) var pulse_speed := 2.0
@export_range(0.0, 1.0) var pulse_depth := 0.5
@export var glow_color := Color.WHITE:
	set(value):
		glow_color = value
		queue_redraw()
@export_range(1.0, 12.0) var glow_width := 5.0:
	set(value):
		glow_width = value
		queue_redraw()

var _time := 0.0

func _ready() -> void:
	# Additive blending makes the lines brighten the tiles underneath
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	z_index = 1  # stay above the tiles, even with Y Sort on

	var layer := get_parent() as TileMapLayer
	if layer and not layer.changed.is_connected(queue_redraw):
		layer.changed.connect(queue_redraw)
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	var level := intensity
	if pulse:
		var wave := 0.5 + 0.5 * sin(_time * pulse_speed)
		level *= 1.0 - pulse_depth * wave
	self_modulate.a = level  # no redraw needed

func _draw() -> void:
	var layer := get_parent() as TileMapLayer
	if not layer or not layer.tile_set:
		return

	var half := Vector2(layer.tile_set.tile_size) / 2.0
	var corners := [Vector2(0, -half.y), Vector2(half.x, 0),
			Vector2(0, half.y), Vector2(-half.x, 0)]

	# Collect each edge once, so shared edges aren't twice as bright
	var edges := {}
	for cell in layer.get_used_cells():
		var center := layer.map_to_local(cell)
		for i in 4:
			var a: Vector2 = center + corners[i]
			var b: Vector2 = center + corners[(i + 1) % 4]
			edges[Vector2i((a + b).round())] = [a, b]

	var points := PackedVector2Array()
	for edge in edges.values():
		points.append(edge[0])
		points.append(edge[1])
	if points.is_empty():
		return

	# Wide and faint, then narrow and bright
	draw_multiline(points, Color(glow_color, 0.10), glow_width)
	draw_multiline(points, Color(glow_color, 0.20), glow_width * 0.5)
	draw_multiline(points, Color(glow_color, 0.80), 1.0)

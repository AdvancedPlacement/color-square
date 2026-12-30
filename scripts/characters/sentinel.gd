extends Character

const RED := 0  # column in your tile strip (blue 1, green 2, gold 3)

# Before moving: paint a nearby tile red
func _perform_ability(cell: Vector2i) -> bool:
	if board.layer.get_cell_source_id(cell) == -1 or board.cell_distance(board.cells[self], cell) > 2:
		return false
	board.layer.set_cell(cell, board.layer.get_cell_source_id(cell), Vector2i(RED, 0))
	return true

# After moving: 3+ red tiles gives a 30% stronger blast
func _after_move(walked: Array[Vector2i]) -> void:
	var reds := 0
	for cell in walked:
		if board.layer.get_cell_atlas_coords(cell).x == RED:
			reds += 1
	if reds >= 3:
		for other in board.characters_within(board.cells[self], 3):
			if other != self:
				other.take_damage(roundi(20 * 1.3))

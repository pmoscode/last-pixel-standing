extends Area2D


## Direction away from the first overlapping neighbour, or zero.
func get_push_vector() -> Vector2:
	if not has_overlapping_areas():
		return Vector2.ZERO
	return get_overlapping_areas()[0].global_position.direction_to(global_position)

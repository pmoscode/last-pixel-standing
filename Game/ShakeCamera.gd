extends Camera2D
## Follows the player (via RemoteTransform2D) and shakes on impact.

var _strength := 0.0


func _ready() -> void:
	add_to_group("shake_camera")


func shake(strength: float) -> void:
	_strength = maxf(_strength, strength)


func _process(delta: float) -> void:
	_strength = move_toward(_strength, 0.0, delta * 18.0)
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _strength

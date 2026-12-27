extends "res://Characters/Enemies/GenericEnemy.gd"
## Every blow splits it into two small ones. Salt and fire finish it for good.

const Slimelet := preload("res://Characters/Enemies/Slimelet.tscn")
const CLEAN := ["", "salt", "fire"]


func _die(kind: String) -> void:
	if not kind in CLEAN:
		for side: float in [-1.0, 1.0]:
			var slimelet := Slimelet.instantiate()
			map.add_enemy.call_deferred(slimelet, global_position + Vector2(side * 10.0, 0), Vector2(side * 170.0, -40.0))
	super(kind)

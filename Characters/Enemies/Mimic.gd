extends "res://Characters/Enemies/GenericEnemy.gd"
## Looks like a chest until the hero is close. Leaves a real one behind.

const CHEST := preload("res://Ressources/Items/Itemchest/chest.png")
const MIMIC := preload("res://Characters/Enemies/Mimic/mimic.png")

@export_enum("dynamite", "bear_trap", "salt") var loot := "dynamite"


func sleep() -> void:
	asleep = true
	sprite.texture = CHEST
	glow.color = Color(1, 0.8, 0.4)


func wake() -> void:
	if not asleep:
		return
	asleep = false
	_stunned = 0.35 # the hero gets a moment to jump away
	sprite.texture = MIMIC
	glow.color = glow_color
	Fx.burst(self, global_position + _sprite_origin, Color(0.8, 0.5, 0.25), 14, 90.0)
	Fx.shake(self, 2.0)


func _animate(delta: float) -> void:
	if not asleep:
		super(delta)
		return
	# Whoever looks closely sees it shiver now and then
	_time += delta
	sprite.rotation = sin(_time * 40.0) * 0.05 if fmod(_time, 3.5) < 0.25 else 0.0


func _die(kind: String) -> void:
	map.spawn_chest.call_deferred(loot, global_position + Vector2(0, -10))
	super(kind)

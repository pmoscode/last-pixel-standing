extends Area2D

signal hurtanimation_finished

const HitEffect := preload("res://Effects/HitEffect.tscn")


func create_hit_effect(sprite_position: Vector2, direction_factor: float) -> void:
	var effect: AnimatedSprite2D = HitEffect.instantiate()
	get_tree().current_scene.add_child(effect)
	effect.global_position = global_position + Vector2(sprite_position.x * direction_factor, 0)
	effect.reset_physics_interpolation()
	effect.animation_finished.connect(hurtanimation_finished.emit)

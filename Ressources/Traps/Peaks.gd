extends Area2D

@export var hit_points := 1

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite
@onready var sound: AudioStreamPlayer = $AudioStreamPlayer2D


func _on_body_entered(_body: Node2D) -> void:
	_trigger()


func _on_hitbox_area_entered(area: Area2D) -> void:
	var target := area.get_parent()
	if target.has_method("hurt") and not target.is_in_group("enemy_air"):
		target.hurt(hit_points)
		_trigger()


func _trigger() -> void:
	animated_sprite.play("hurt")
	sound.play()


func _on_animation_finished() -> void:
	animated_sprite.stop()

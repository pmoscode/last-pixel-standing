extends Area2D

@export var hit_points := 1

var is_active := true

@onready var animation: AnimatedSprite2D = $AnimatedSprite
@onready var hitbox: Area2D = $Hitbox
@onready var sound: AudioStreamPlayer = $AudioStreamPlayer2D


func _on_hitbox_area_entered(area: Area2D) -> void:
	var target := area.get_parent()
	if target.is_in_group("enemy_air") or not target.has_method("hurt"):
		return
	is_active = false
	target.hurt(hit_points)
	animation.play("action")
	sound.play()
	Fx.burst(self, hitbox.global_position + Vector2(9, 10), Color(0.9, 0.9, 1.0), 8, 60.0)
	Fx.shake(self, 2.0)
	hitbox.queue_free()


func trap_is_active() -> bool:
	return is_active

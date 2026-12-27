extends Area2D

@export var hit_points := 1

var kind := "blast"
var is_active := true

@onready var sprite: Sprite2D = $Dynamite
@onready var fuse: CPUParticles2D = $Fuse
@onready var explosion: AnimatedSprite2D = $Explosion
@onready var collision_shape: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var sound: AudioStreamPlayer = $AudioStreamPlayer2D


func _on_hitbox_area_entered(area: Area2D) -> void:
	var target := area.get_parent()
	if not Global.can_hurt(target, kind):
		return
	is_active = false
	target.hurt(hit_points, kind)
	if explosion.visible:
		return
	explosion.show()
	explosion.play("explode")
	sound.play()
	fuse.hide()
	var center := collision_shape.global_position
	Fx.light_flash(self, center, Color(1.0, 0.6, 0.25), 1.6, 3.5, 0.9)
	Fx.burst(self, center, Color(1.0, 0.55, 0.15), 50, 190.0)
	Fx.shake(self, 8.0)


func _on_explosion_finished() -> void:
	queue_free()


func _on_explosion_frame_changed() -> void:
	match explosion.frame:
		4: collision_shape.set_deferred("disabled", true)
		5: sprite.hide()


func trap_is_active() -> bool:
	return is_active

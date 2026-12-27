extends Area2D
## Opens as soon as enough bodies stand on it. Stays an open pit afterwards.

@export var hit_points := 10
@export_range(1, 4) var bodies_need_to_release := 2

var kind := "pit"
var bodies_on_trap := 0
var is_open := false

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite
@onready var sound: AudioStreamPlayer2D = $AudioStreamPlayer2D


func _on_hitbox_area_entered(area: Area2D) -> void:
	var target := area.get_parent()
	if not _triggers(target):
		return
	if not is_open:
		if bodies_on_trap < bodies_need_to_release:
			return
		is_open = true
		animated_sprite.play("action")
		sound.play()
		Fx.shake(self, 4.0)
	target.hurt(hit_points, kind)


func _on_body_entered(body: Node2D) -> void:
	if _triggers(body):
		bodies_on_trap += 1


func _on_body_exited(body: Node2D) -> void:
	if _triggers(body):
		bodies_on_trap -= 1


func _triggers(body: Node) -> bool:
	return body.is_in_group("enemy_floor") or body.is_in_group("player")

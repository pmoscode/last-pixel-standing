extends Area2D

@export var hit_points := 1

var kind := "fire"

@onready var stream: CPUParticles2D = $Stream
@onready var light: PointLight2D = $Light
@onready var timer: Timer = $Timer
@onready var sound: AudioStreamPlayer = $AudioStreamPlayer2D


func _on_body_entered(_body: Node2D) -> void:
	_fire()


func _on_hitbox_area_entered(area: Area2D) -> void:
	var target := area.get_parent()
	if Global.can_hurt(target, kind):
		target.hurt(hit_points, kind)
		_fire()


func _fire() -> void:
	stream.emitting = true
	timer.start()
	light.energy = 2.6
	sound.play()


func _on_timer_timeout() -> void:
	stream.emitting = false
	create_tween().tween_property(light, "energy", 0.35, 0.4)

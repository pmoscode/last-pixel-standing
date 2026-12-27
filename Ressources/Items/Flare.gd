extends Node2D
## Burns up in one bright flash: banishes wraiths and dazzles everybody else.

const DELAY := 0.4
const RADIUS := 95.0
const DAZZLE_SECONDS := 1.4

var kind := "light"
var is_active := true

@onready var sprite: Sprite2D = $Sprite
@onready var light: PointLight2D = $Light
@onready var sound: AudioStreamPlayer = $AudioStreamPlayer2D


func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(light, "energy", 2.5, DELAY)
	tween.tween_callback(_flash)


func trap_is_active() -> bool:
	return is_active


func _flash() -> void:
	is_active = false
	sprite.hide()
	light.hide()
	sound.play()
	sound.finished.connect(queue_free)
	Fx.light_flash(self, sprite.global_position, Color(1.0, 0.95, 0.75), 2.6, 5.0, 0.9)
	Fx.burst(self, sprite.global_position, Color(1.4, 1.3, 0.9), 50, 220.0)
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.global_position.distance_to(sprite.global_position) > RADIUS:
			continue
		if Global.can_hurt(enemy, kind):
			enemy.hurt(1, kind)
		else:
			enemy.daze(DAZZLE_SECONDS)

extends Area2D
## Pix is a lamplighter: walking past lights the lamp for a while, and no wraith survives its glow.

const RADIUS := 90.0
const BURN_SECONDS := 3.0
const COOLDOWN_SECONDS := 3.0

var kind := "light"
var is_burning := false
var _resting := false

@onready var light: PointLight2D = $Light
@onready var sprite: Sprite2D = $Sprite
@onready var sound: AudioStreamPlayer = $AudioStreamPlayer2D


func _on_body_entered(_body: Node2D) -> void:
	_ignite()


func _physics_process(_delta: float) -> void:
	if not is_burning:
		return
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.global_position.distance_to(global_position) < RADIUS and Global.can_hurt(enemy, kind):
			enemy.hurt(1, kind)


func _ignite() -> void:
	if is_burning or _resting:
		return
	is_burning = true
	sound.play()
	Fx.burst(self, light.global_position, Color(1.0, 0.85, 0.4), 16, 60.0)
	var tween := create_tween()
	tween.tween_property(light, "energy", 1.9, 0.15)
	tween.parallel().tween_property(sprite, "modulate", Color(1.7, 1.5, 1.1), 0.15)
	tween.tween_interval(BURN_SECONDS)
	tween.tween_callback(_go_out)
	tween.tween_property(light, "energy", 0.0, 0.4)
	tween.parallel().tween_property(sprite, "modulate", Color(0.7, 0.7, 0.75), 0.4)
	tween.tween_interval(COOLDOWN_SECONDS)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.2)
	tween.tween_callback(_ready_again)


func _go_out() -> void:
	is_burning = false
	_resting = true


func _ready_again() -> void:
	_resting = false
	if has_overlapping_bodies():
		_ignite()

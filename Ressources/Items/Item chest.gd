extends Area2D

@export_enum("dynamite", "bear_trap", "salt", "flare", "water") var weapon_type := "dynamite"

@onready var sound: AudioStreamPlayer = $AudioStreamPlayer2D
@onready var sprite: Sprite2D = $Sprite
@onready var glow: PointLight2D = $Glow


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	sprite.hide()
	$Shadow.hide()
	glow.hide()
	Fx.burst(self, global_position, Color(1.0, 0.8, 0.3), 18, 70.0)
	sound.play()
	body.add_item(weapon_type)


func _on_audio_finished() -> void:
	queue_free()

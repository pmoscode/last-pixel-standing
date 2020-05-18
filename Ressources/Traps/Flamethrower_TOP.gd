extends Area2D

onready var animatedSprite = $Stream
onready var sound = $AudioStreamPlayer2D

func _on_Stream_animation_finished():
	animatedSprite.stop()
	animatedSprite.frame = 0

func _on_Flamethrower_TOP_body_entered(_body):
	animatedSprite.play("fire")
	sound.play()

func _on_Hitbox_body_entered(_body):
	if animatedSprite.frame == 2:
		animatedSprite.frame = 0
	animatedSprite.play("fire")
	sound.play()

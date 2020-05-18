extends Area2D

onready var animatedSprite = $AnimatedSprite
onready var sound = $AudioStreamPlayer2D

func _on_AnimatedSprite_animation_finished():
	animatedSprite.stop()
	animatedSprite.frame = 0

func _on_Peaks_body_entered(_body):
	animatedSprite.play("hurt")
	sound.play()

func _on_Hitbox_area_entered(_area):
	if animatedSprite.frame == 5:
		animatedSprite.frame = 0
	animatedSprite.play("hurt")
	sound.play()

extends Area2D

onready var animatedSprite = $AnimatedSprite

func _on_AnimatedSprite_animation_finished():
	animatedSprite.stop()
	animatedSprite.frame = 0

func _on_Peaks_body_entered(body):
	animatedSprite.play("hurt")

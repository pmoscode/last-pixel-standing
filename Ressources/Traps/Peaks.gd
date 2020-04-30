extends Area2D

onready var animatedSprite = $AnimatedSprite

func _on_AnimatedSprite_animation_finished():
	animatedSprite.stop()
	animatedSprite.frame = 0

func _on_Peaks_body_entered(body):
	print("Body entered: " + body.name)
	animatedSprite.play("hurt")

func _on_Hitbox_area_entered(area):
	if animatedSprite.frame == 5:
		animatedSprite.frame = 0
	animatedSprite.play("hurt")

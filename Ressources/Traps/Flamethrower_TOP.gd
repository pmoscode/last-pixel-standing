extends Area2D

onready var animatedSprite = $Stream

func _on_Stream_animation_finished():
	animatedSprite.stop()
	animatedSprite.frame = 0

func _on_Flamethrower_TOP_body_entered(body):
	print("object")
	print("Body entered: " + body.name)
	animatedSprite.play("fire")

func _on_Hitbox_body_entered(body):
	print("hitbox")
	if animatedSprite.frame == 2:
		animatedSprite.frame = 0
	animatedSprite.play("fire")

extends Area2D

onready var sprite = $Dynamite
onready var animatedSprite = $Explosion

func _on_Hitbox_body_entered(body):
	animatedSprite.visible = true
	animatedSprite.play("explode")

func _on_Explosion_animation_finished():
	queue_free()

func _on_Explosion_frame_changed():
	if animatedSprite.frame == 5:
		sprite.visible = false

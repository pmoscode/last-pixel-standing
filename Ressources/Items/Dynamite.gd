extends Area2D

onready var sprite = $Dynamite
onready var animatedSprite = $Explosion
onready var collision_shape = $Hitbox/CollisionShape2D
onready var sound = $AudioStreamPlayer2D

func _on_Hitbox_body_entered(_body):
	animatedSprite.visible = true
	if not animatedSprite.is_playing():
		animatedSprite.play("explode")
		sound.play()

func _on_Explosion_animation_finished():
	queue_free()

func _on_Explosion_frame_changed():
	if animatedSprite.frame == 4:
		collision_shape.disabled = true
	
	if animatedSprite.frame == 5:
		sprite.visible = false

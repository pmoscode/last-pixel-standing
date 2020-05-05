extends Area2D

export(int) var hit_points = 1

onready var open_sprite = $Open
onready var close_sprite = $Close
onready var hitbox = $Hitbox
onready var sound = $AudioStreamPlayer2D

func _on_Hitbox_area_entered(area):
	if area.get_parent().is_in_group("enemy"):
		area.get_parent().hurt(hit_points)
	else:
		area.get_parent().die()
	open_sprite.visible = false
	close_sprite.visible = true
	sound.play()
	call_deferred("remove_child", hitbox)
	# self.remove_child(hitbox)  # When "Hitbox" removed => Player's / Enemy's "hurtbox" won't notified 

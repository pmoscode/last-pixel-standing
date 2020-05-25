extends Area2D

export(int) var hit_points = 1

onready var open_sprite = $Open
onready var close_sprite = $Close
onready var hitbox = $Hitbox
onready var sound = $AudioStreamPlayer2D

func _on_Hitbox_area_entered(area):	
	if area.get_parent().is_in_group("enemy"):
		if not area.get_parent().is_in_group("enemy_air"):
			area.get_parent().hurt(hit_points)
			destroy()
	elif area.get_parent().name == "Player":
		area.get_parent().die()
		destroy()
		
func destroy():
	open_sprite.visible = false
	close_sprite.visible = true
	sound.play()
	call_deferred("remove_child", hitbox)

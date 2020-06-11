extends Area2D

export(int) var hit_points = 1

onready var open_sprite = $Open
onready var close_sprite = $Close
onready var hitbox = $Hitbox
onready var sound = $AudioStreamPlayer2D

var is_active = true

func _on_Hitbox_area_entered(area):	
	if not area.get_parent().is_in_group("enemy_air"):
		if area.get_parent().has_method("hurt"):
			is_active = false
			area.get_parent().hurt(hit_points)
			destroy()

func destroy():
	open_sprite.visible = false
	close_sprite.visible = true
	sound.play()
	call_deferred("remove_child", hitbox)

func trap_is_active():
	return is_active

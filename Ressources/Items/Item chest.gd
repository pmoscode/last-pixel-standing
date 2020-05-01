extends Area2D

export(String, "dynamite", "bear_trap") var weapon_type = "dynamite"

func _on_Item_chest_body_entered(body):
	print("Weapon type: " + weapon_type)
	if body.name == "Player":
		body.add_item(weapon_type)
		queue_free()

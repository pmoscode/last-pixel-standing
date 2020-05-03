extends Area2D

signal player_exited

func _on_Exit_body_entered(body):
	if body.name == "Player":
		emit_signal("player_exited")

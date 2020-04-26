extends Node2D

onready var gameOverLabel = $HUD/Control
onready var player = $Player

func _on_Player_player_died():
	print("game over")
	gameOverLabel.show()
	player.queue_free()

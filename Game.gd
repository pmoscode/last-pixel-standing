extends Node2D

var player_data = PlayerData
onready var player = $Player

func _ready():
	player_data.player = player

func _on_Player_player_died():
	print("game over")
	player_data.player = null
	get_tree().reload_current_scene()


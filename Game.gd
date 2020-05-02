extends Node2D

var player_data = PlayerData
var current_map = 1 # Maps 1, 2, 3 are training levels
onready var player = $Player
onready var camera = $Camera2D

func _ready():
	player_data.player = player
	player_data.items = {}
	set_map(1)

func set_map(map: int):
	var map_name = "Map_" + str(map)
	var map_scene = load("res://Maps/" + map_name + ".tscn")
	var map_node = map_scene.instance()
	
	if has_node("CurrentMap"):
		remove_child(get_node("CurrentMap"))
	
	add_child(map_node)
	setup_environment(map_node.get_node("Map_Settings"))

func setup_environment(settings_node):	
	camera.limit_right = settings_node.camera_limit_right
	camera.limit_bottom = settings_node.camera_limit_bottom

func _on_Player_player_died():
	print("game over")
	player_data.player = null
	get_tree().reload_current_scene()

func _on_Player_player_dropped_item(item):
	
	pass # Replace with function body.

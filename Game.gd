extends Node2D

var item_dynamite = preload("res://Ressources/Items/Dynamite.tscn")
var item_bear_trap = preload("res://Ressources/Items/BaerTrap.tscn")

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
	current_map = map
	
	if has_node("CurrentMap"):
		remove_child(get_node("CurrentMap"))
	
	add_child(map_node)
	setup_environment(map_node.get_node("Map_Settings"))

func setup_environment(settings_node: Node2D):	
	camera.limit_right = settings_node.camera_limit_right
	camera.limit_bottom = settings_node.camera_limit_bottom

func _on_Player_player_died():
	print("game over")
	player_data.player = null
	get_tree().reload_current_scene()

func _on_Player_player_dropped_item(item: String):
	print("Item dropped: " + item)
	print("Velocity: " + str(player.velocity))
	# -x = left
	#  x = right
	#  y = down
	# -y = up
	if player_data.has_item(item):
		var item_instance = null
		match item:
			"dynamite":
				item_instance = item_dynamite.instance()
			"bear_trap":
				item_instance = item_bear_trap.instance()
				
		item_instance.global_position = player.global_position
		item_instance.z_index = 2
		get_node("Map_" + str(current_map) + "/Traps").add_child(item_instance)
		player_data.remove_item(item)
	

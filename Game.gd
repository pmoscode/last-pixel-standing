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
	setup_map(1)
	
func setup_map(map: int):
	current_map = map
	var map_name = get_current_map_name()
	var map_scene = load("res://Maps/" + map_name + ".tscn")
	var map_node = map_scene.instance()
	map_node.connect("map_finished", self, "change_map")
	map_node.setup_map(1)
	setup_environment(map_node)
	
	if has_node(map_name):
		remove_child(get_node(map_name))
	
	add_child(map_node)

func setup_environment(settings: Node2D):	
	camera.limit_right = settings.camera_limit_right
	camera.limit_bottom = settings.camera_limit_bottom

func get_current_map_name():
	return "Map_" + str(current_map)

func get_current_map_node():
	return get_node(get_current_map_name())

func change_map():
	print("here the next map would come")
	# setup_map(current_map + 1)	

func _on_Player_player_died():
	print("game over")
	player_data.player = null
	get_tree().reload_current_scene()

func _on_Player_player_dropped_item(item: String):
	if player_data.has_item(item):
		var direction = player.velocity.normalized() * Vector2(-1, -1)
		var correction = Vector2(60, 45) # Why the hell I have to do this???
		var check_correction = Vector2(-55, -30) # Why the hell I have to do this too???
		var item_position = player.global_position + correction + (direction * Vector2(40, 40))
		var object_check_position = item_position + check_correction
		
		if not is_object_on_position(object_check_position):			
			var item_instance = null
			match item:
				"dynamite":
					item_instance = item_dynamite.instance()
				"bear_trap":
					item_instance = item_bear_trap.instance()		
			
			item_instance.global_position = item_position
			item_instance.z_index = 2
			#item_instance.get_node("Hitbox/CollisionShape2D").disabled = true
			get_current_map_node().get_node("Traps").add_child(item_instance)
			player_data.remove_item(item)
		else:
			print("Object on position: " + str(item_position))

func is_object_on_position(position):
	var space_state = get_world_2d().direct_space_state
	var result = space_state.intersect_point(position)
	
	print(result)
	
	return len(result) != 0

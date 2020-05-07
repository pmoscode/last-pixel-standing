extends Node2D

var camera_limit_right = 1000 setget ,get_camera_limit_right 
var camera_limit_bottom = 700 setget ,get_camera_limit_bottom
export(Vector2) var player_position = Vector2(200, 150) setget ,get_player_position

signal map_finished

func get_camera_limit_right():
	return camera_limit_right
	
func get_camera_limit_bottom():
	return camera_limit_bottom
	
func get_player_position():
	return player_position

func setup_map(difficulty: int):
	set_difficulty(difficulty)
	connect_enemies()
	exit_visible(false)

func set_difficulty(difficulty: int):
	pass
	
func connect_enemies():
	var enemies_node = get_node("Enemies")
	for enemy in enemies_node.get_children():
		enemy.connect("enemy_died", self, "enemy_died")

func enemy_died():
	var enemies_count = get_enemy_count()
	print("enemy died. Remaining: " + str(enemies_count))
	if enemies_count == 0:
		exit_visible(true)
	
func get_enemy_count():
	return get_node("Enemies").get_child_count() - 1

func exit_visible(visible: bool):
	var exit_node = get_node("Items/Exit")
	var exit_collision_node = get_node("Items/Exit/CollisionShape2D")
	if visible:
		exit_node.visible = true
		exit_collision_node.disabled = false
	else:
		exit_node.visible = false
		exit_collision_node.disabled = true

func _on_Exit_player_exited():
	emit_signal("map_finished")

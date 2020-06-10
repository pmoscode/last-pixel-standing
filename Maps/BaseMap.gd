extends Node2D

signal map_finished
signal exit_is_visible

export(String) var map_name = "Map"

var counter = 1
var exit_visible_state = false

func _process(delta):
	if counter >= 500:
		enemy_died()
		counter = 1
	counter += 1

func get_camera_limit_right():
	return get_node("CameraLimit").position.x

func get_camera_limit_bottom():
	return get_node("CameraLimit").position.y

func get_player_position():
	return get_node("PlayerMarker").position

func setup_map(difficulty: int):
	set_difficulty(difficulty)
	connect_enemies()
	exit_visible(false)

func set_difficulty(difficulty: int):
	var enemy_speed_offset = 0

	match difficulty:
		0: enemy_speed_offset = -10
		1: enemy_speed_offset = -10
		4: enemy_speed_offset = 8
		5: enemy_speed_offset = 15

	apply_speed_offset_to_enemies(enemy_speed_offset)

func apply_speed_offset_to_enemies(speed_offset):
	var enemies_node = get_node("Enemies")
	for enemy in enemies_node.get_children():
		enemy.MAX_SPEED += speed_offset

func connect_enemies():
	var enemies_node = get_node("Enemies")
	for enemy in enemies_node.get_children():
		enemy.connect("enemy_died", self, "enemy_died")

func enemy_died():
	var enemies_count = get_enemy_count()
	if enemies_count <= 0 and not exit_visible_state:
		exit_visible(true)

func get_enemy_count():
	return get_node("Enemies").get_child_count()

func exit_visible(visible: bool):
	var exit_node = get_node("Items/Exit")
	var exit_collision_node = get_node("Items/Exit/CollisionShape2D")
	if visible:
		exit_node.visible = true
		exit_collision_node.disabled = false
		exit_visible_state = true
		emit_signal("exit_is_visible")
	else:
		exit_node.visible = false
		exit_collision_node.disabled = true

func _on_Exit_player_exited():
	emit_signal("map_finished")

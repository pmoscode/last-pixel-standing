extends Node2D

var camera_limit_right = 1000 setget ,get_camera_limit_right 
var camera_limit_bottom = 700 setget ,get_camera_limit_bottom

func get_enemy_count():
	var enemy_node = self.get_parent().get_node("Enemies") 
	
	return enemy_node.get_child_count()

func get_camera_limit_right():
	return camera_limit_right
	
func get_camera_limit_bottom():
	return camera_limit_bottom

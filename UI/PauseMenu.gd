extends Control

signal continued


func focus() -> void:
	$Panel/VBox/Continue.grab_focus()


func _on_continue_pressed() -> void:
	continued.emit()


func _on_menu_pressed() -> void:
	get_tree().paused = false
	Global.player = null
	Global.preselected_map = -1
	Global.test_map = false
	get_tree().change_scene_to_file("res://UI/MainMenu.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()

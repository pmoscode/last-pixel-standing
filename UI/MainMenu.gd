extends Control

onready var difficulty_dialog = $DifficultyDialog
onready var how_to_play_dialog = $HowToPlayDialog
onready var difficulty_label = $MarginContainer/VBoxContainer/VBoxContainer/Difficulty
onready var difficulty_settings = $DifficultyDialog/ItemList

func _ready():
	difficulty_settings.add_item(Global.difficulty_options.ewt)
	difficulty_settings.add_item(Global.difficulty_options.ewot)
	difficulty_settings.add_item(Global.difficulty_options.nwt)
	difficulty_settings.add_item(Global.difficulty_options.nwot)
	difficulty_settings.add_item(Global.difficulty_options.h)
	difficulty_settings.add_item(Global.difficulty_options.n)
	
	change_difficulty_button_text()
	Global.load_game_data()
	
func change_difficulty_button_text():
	var difficulty = Global.difficulty
	var difficulty_key = Global.get_difficulty_of_menu_index(difficulty)
	
	var text = "Difficulty (" + Global.difficulty_options[difficulty_key] + ")"
	difficulty_label.text = text

func _on_StartGame_pressed():
	if Input.is_action_pressed("ui_cheat_test_map"):
		Global.debug_hints.test_map = true
	
	get_tree().change_scene("res://Game/Game.tscn")

func _on_Difficulty_pressed():
	difficulty_dialog.popup()

func _on_Exit_pressed():
	get_tree().quit()

func _on_ItemList_item_selected(index):
	if difficulty_settings.is_item_selectable(index):
		Global.difficulty = index
		difficulty_dialog.hide()
		change_difficulty_button_text()

func _on_HowToPlay_pressed():
	how_to_play_dialog.popup()

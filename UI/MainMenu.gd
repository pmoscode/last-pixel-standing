extends Control

const CHAPTERS := [
	["I  The Dungeon", 4, 13],
	["II  The Drowned Crypt", 14, 17],
	["III  The Ember Forge", 18, 21],
]

@onready var buttons: VBoxContainer = $Buttons
@onready var difficulty_button: Button = $Buttons/Difficulty
@onready var difficulty_list: ItemList = $Dialogs/Difficulty/VBox/ItemList
@onready var difficulty_text: Label = $Dialogs/Difficulty/VBox/Text
@onready var map_chapters: VBoxContainer = $Dialogs/MapSelect/VBox/Chapters
@onready var dialogs: Control = $Dialogs


func _ready() -> void:
	get_tree().paused = false
	Music.play("menu")
	for option in Global.DIFFICULTIES:
		difficulty_list.add_item(option)
	_update_difficulty_text()
	_build_map_select()
	$Version.text = "v" + ProjectSettings.get_setting("application/config/version")
	$Buttons/StartGame.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_close_dialogs()


func _update_difficulty_text() -> void:
	difficulty_button.text = Global.DIFFICULTIES[Global.difficulty]
	difficulty_text.text = Global.rules.text


func _build_map_select() -> void:
	for chapter: Array in CHAPTERS:
		var title := Label.new()
		title.text = chapter[0]
		title.theme_type_variation = "Heading"
		map_chapters.add_child(title)
		var grid := GridContainer.new()
		grid.columns = 5
		map_chapters.add_child(grid)
		for map: int in range(chapter[1], chapter[2] + 1):
			var button := Button.new()
			var unlocked: bool = map <= Global.game_data.max_map
			button.text = "%d - %s" % [map - Global.TUTORIAL_MAPS, Global.MAP_NAMES[map] if unlocked else "???"]
			button.disabled = not unlocked
			button.custom_minimum_size = Vector2(158, 34)
			button.add_theme_font_size_override("font_size", 16)
			button.pressed.connect(_start.bind(map))
			grid.add_child(button)


func _start(preselected := -1) -> void:
	Global.test_map = Input.is_action_pressed("ui_cheat_test_map")
	Global.init_player_current_lifes()
	Global.player_items.clear()
	Global.current_map = 0
	Global.defeats = 0
	Global.preselected_map = preselected
	if preselected > -1 or Global.test_map:
		get_tree().change_scene_to_file("res://Game/Game.tscn")
	else:
		Global.story = "intro"
		get_tree().change_scene_to_file("res://Game/Story.tscn")


func _open(dialog: String) -> void:
	dialogs.show()
	for child in dialogs.get_children():
		child.visible = child.name == dialog or child.name == "Shade"
	var focus: Control = difficulty_list if dialog == "Difficulty" else dialogs.get_node(dialog + "/VBox/Close")
	focus.grab_focus()
	if dialog == "Difficulty":
		difficulty_list.select(Global.difficulty)


func _close_dialogs() -> void:
	dialogs.hide()
	$Buttons/StartGame.grab_focus()


func _on_difficulty_chosen(index: int) -> void:
	Global.difficulty = index
	_update_difficulty_text()


func _on_difficulty_activated(_index: int) -> void:
	_close_dialogs()


func _on_exit_pressed() -> void:
	get_tree().quit()

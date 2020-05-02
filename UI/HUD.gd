extends Control

onready var dynamite_count = $HBoxContainer/DynamiteCount
onready var beartrap_count = $HBoxContainer/BaerTrapCount

onready var playerData = PlayerData

func _ready():
	playerData.connect("item_changed", self, "set_ui_items")

func set_ui_items(item, new_value):
	print("got item: " + item)
	print("got value: " + str(new_value))
	match item:
		"dynamite":
			dynamite_count.text = str(new_value)
		"bear_trap":
			beartrap_count.text = str(new_value)

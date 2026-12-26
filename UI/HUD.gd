extends Control

@onready var _counters := {
	"dynamite": $Items/HBox/DynamiteCount,
	"bear_trap": $Items/HBox/BearTrapCount,
}


func _ready() -> void:
	Global.player_item_changed.connect(_on_player_item_changed)
	Global.player_lifes_changed.connect(_update_lifes)
	_update_lifes()


func _on_player_item_changed(item: String, new_value: int) -> void:
	var label: Label = _counters[item]
	label.text = str(new_value)
	label.modulate = Color(2, 1.6, 0.6)
	create_tween().tween_property(label, "modulate", Color.WHITE, 0.4)


func _update_lifes() -> void:
	var lifes := Global.player_current_lifes
	$Lifes/HBox/Full.visible = lifes > 0
	$Lifes/HBox/Full.custom_minimum_size.x = lifes * 30
	$Lifes/HBox/Empty.visible = lifes < 4
	$Lifes/HBox/Empty.custom_minimum_size.x = (4 - lifes) * 30

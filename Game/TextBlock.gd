extends Node2D

@export_multiline var text_string := ""
@export var box_dimension := Vector2(180, 80)

@onready var text_box: PanelContainer = $TextBox


func _ready() -> void:
	$TextBox/Label.text = text_string
	text_box.size = box_dimension


func _on_body_entered(_body: Node2D) -> void:
	text_box.show()
	text_box.modulate.a = 0.0
	create_tween().tween_property(text_box, "modulate:a", 1.0, 0.25)


func _on_body_exited(_body: Node2D) -> void:
	text_box.hide()

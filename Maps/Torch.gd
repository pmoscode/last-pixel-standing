extends Node2D

@export var color := Color(1.0, 0.62, 0.28)
@export var lit := true

var _seed := randf() * 100.0

@onready var light: PointLight2D = $Light


func _ready() -> void:
	$Flame.emitting = lit
	light.visible = lit
	set_process(lit)
	if not lit:
		return
	light.color = color
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	ramp.colors = PackedColorArray([color.lerp(Color.WHITE, 0.6) * 1.9, color * 1.6, Color(color, 0.0)])
	$Flame.color_ramp = ramp


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001 + _seed
	light.energy = 1.35 + 0.12 * sin(t * 9.0) + 0.10 * sin(t * 23.0)

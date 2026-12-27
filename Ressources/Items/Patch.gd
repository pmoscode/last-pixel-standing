extends Area2D
## Salt or water on the floor: finishes the enemies that cannot stand it and
## slows down everybody else who walks through. The hero does not mind.

const LIFETIME := 12.0

@export_enum("salt", "water") var kind := "salt"
@export var color := Color.WHITE
## A closed puddle instead of scattered grains.
@export var wet := false

var _slowed: Array[Node] = []
var _pixels: Array[Rect2] = []

@onready var sound: AudioStreamPlayer = $AudioStreamPlayer2D


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	_scatter()
	sound.play()
	Fx.burst(self, global_position + Vector2(9, 10), color, 14, 60.0)
	var tween := create_tween()
	tween.tween_interval(LIFETIME - 2.0)
	tween.tween_property(self, "modulate:a", 0.0, 2.0)
	tween.tween_callback(queue_free)


func _exit_tree() -> void:
	for enemy in _slowed:
		if is_instance_valid(enemy):
			enemy.slowed -= 1
	_slowed.clear()


func trap_is_active() -> bool:
	return not is_queued_for_deletion()


func _on_area_entered(area: Area2D) -> void:
	var target := area.get_parent()
	if Global.can_hurt(target, kind):
		target.hurt(1, kind)
		sound.play()
		Fx.burst(self, target.global_position + Vector2(0, -12), color, 26, 90.0)
	elif target.is_in_group("enemy_floor"):
		target.slowed += 1
		_slowed.append(target)


func _on_area_exited(area: Area2D) -> void:
	var target := area.get_parent()
	if target in _slowed:
		target.slowed -= 1
		_slowed.erase(target)


func _scatter() -> void:
	for y in range(-14, 15, 2):
		for x in range(-24, 25, 2):
			var distance := Vector2(x / 24.0, y / 14.0).length() + randf() * 0.18
			if distance < 1.0 and (wet or randf() > 0.35 + distance * 0.5):
				_pixels.append(Rect2(9 + x, 10 + y, 2, 2))


func _draw() -> void:
	for pixel in _pixels:
		var shade := 0.75 + 0.5 * fposmod(pixel.position.x * 0.37 + pixel.position.y * 0.73, 1.0) * (0.4 if wet else 1.0)
		draw_rect(pixel, Color(color.r * shade, color.g * shade, color.b * shade, color.a))

extends Control
## Shows illustrated story panels with typed text, then moves on.

const PANELS := {
	"intro": [
		["story_1", "Once, the kingdom of Rasteria shone in sixteen million colours."],
		["story_2", "Then the Null Priests came. They prayed to the Void, and pixel by pixel the world went dark."],
		["story_3", "Only a single pixel remained. It fell into the hands of Pix, a lamplighter who had no lamps left to light."],
		["story_4", "Deep below the old dungeon lies the Source, where all colours were born. There the last pixel can be kindled again.\nBut its bearer must never strike a blow, or the light goes out. So let the dungeon do the fighting."],
	],
	"crypt": [
		["story_5", "The gate behind the last guard did not lead out. It led down.\nBelow the dungeon sleeps the Drowned Crypt. When the colours died, the sea forgot where it belonged."],
	],
	"forge": [
		["story_6", "Under the water: fire. In the Ember Forge the Null Priests melt down stolen colours to feed the Void.\nThe pixel in Pix' hands grows warm. It remembers this place."],
	],
	"ending": [
		["story_7", "Pix sets down the last pixel. For one heartbeat nothing happens. Then everything does."],
		["story_8", "Red. Green. Blue. And all the others.\nThey rebuilt the lamps of Rasteria, and every evening somebody has to light them.\n\nCongratulations! You restored the light!"],
	],
}
const CHARS_PER_SECOND := 42.0

var _panels: Array
var _index := -1
var _typing: Tween
var _busy := false

@onready var picture: TextureRect = $Picture
@onready var text: Label = $Box/Text
@onready var hint: Label = $Hint


func _ready() -> void:
	_panels = PANELS[Global.story]
	Music.play("story")
	picture.material.set_shader_parameter("amount", 1.0)
	_next()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_finish()
	elif event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed):
		if _typing != null and _typing.is_running():
			_typing.kill()
			text.visible_ratio = 1.0
			hint.show()
		else:
			_next()


func _next() -> void:
	if _busy:
		return
	_index += 1
	if _index >= _panels.size():
		_finish()
		return
	_busy = true
	hint.hide()
	text.text = ""
	if _index > 0:
		await _pixelate(0.0, 1.0)
	picture.texture = load("res://Game/Story/%s.png" % _panels[_index][0])
	picture.pivot_offset = size / 2.0
	picture.scale = Vector2.ONE
	create_tween().tween_property(picture, "scale", Vector2(1.06, 1.06), 14.0)
	await _pixelate(1.0, 0.0)
	_busy = false
	text.text = _panels[_index][1]
	text.visible_ratio = 0.0
	_typing = create_tween()
	_typing.tween_property(text, "visible_ratio", 1.0, text.text.length() / CHARS_PER_SECOND)
	_typing.tween_callback(hint.show)


func _pixelate(from: float, to: float) -> void:
	await create_tween().tween_method(func(v: float) -> void:
		picture.material.set_shader_parameter("amount", v), from, to, 0.7).finished


func _finish() -> void:
	set_process_unhandled_input(false)
	await create_tween().tween_property($Fader, "color:a", 1.0, 0.6).finished
	get_tree().change_scene_to_file(
		"res://UI/MainMenu.tscn" if Global.story == "ending" else "res://Game/Game.tscn")

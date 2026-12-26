extends Node
## Cross-fades between the background tracks and keeps them running across scenes.

const TRACKS := {
	"menu": [preload("res://Sounds/Music/menu.ogg"), 0.0],
	"dungeon": [preload("res://Sounds/Music/dungeon.ogg"), -9.0],
	"crypt": [preload("res://Sounds/Music/crypt.mp3"), -5.0],
	"forge": [preload("res://Sounds/Music/forge.ogg"), -10.0],
	"story": [preload("res://Sounds/Music/ending.ogg"), -3.0],
}
const SILENCE := -60.0

var current := ""
var _player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func play(track: String, fade := 1.5) -> void:
	if track == current:
		return
	stop(fade)
	current = track
	_player = AudioStreamPlayer.new()
	_player.stream = TRACKS[track][0]
	_player.stream.loop = true
	_player.volume_db = SILENCE
	add_child(_player)
	_player.play()
	create_tween().tween_property(_player, "volume_db", TRACKS[track][1], fade * 0.5)


func stop(fade := 1.5) -> void:
	current = ""
	if _player == null:
		return
	var old := _player
	_player = null
	var tween := create_tween()
	tween.tween_property(old, "volume_db", SILENCE, fade)
	tween.tween_callback(old.queue_free)

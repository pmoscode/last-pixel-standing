extends Node
## Renders scenes to PNG: godot res://tests/screenshots.tscn -- <out dir> menu story 1 5 21 ...

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Global.save_enabled = false
	Global.game_data.max_map = 18
	var args := OS.get_cmdline_user_args()
	reparent.call_deferred(get_tree().root)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = null
	for what in args.slice(1):
		if what == "easy": # for everything that follows
			Global.difficulty = 0
			continue
		if what.begins_with("menu"):
			get_tree().change_scene_to_file("res://UI/MainMenu.tscn")
			await _wait(1.5)
			var dialog := what.trim_prefix("menu")
			if dialog != "":
				get_tree().current_scene._open(dialog)
				await _wait(0.3)
		elif what.begins_with("story"):
			Global.story = what.trim_prefix("story")
			get_tree().change_scene_to_file("res://Game/Story.tscn")
			await _wait(4.0)
		else:
			Global.init_player_current_lifes()
			Global.preselected_map = int(what)
			get_tree().change_scene_to_file("res://Game/Game.tscn")
			await get_tree().scene_changed
			var game := get_tree().current_scene
			await _wait(1.6)
			if not what.ends_with("c"): # c = keep the countdown visible
				game.countdown_ui.hide()
				await _wait(0.2)
			if what.ends_with("h"): # h = the hunt has begun
				while not game.game_started:
					await get_tree().process_frame
				await _wait(1.0)
			if what.ends_with("x"):
				get_tree().current_scene._map.show_exit()
				await _wait(1.5)
			if what.ends_with("b"): # blow something up
				for enemy: Node2D in game._map.enemies.get_children().slice(0, 2):
					var dynamite: Node2D = game.DROPPABLE.dynamite.instantiate()
					dynamite.position = enemy.position + Vector2(-10, -18)
					game._map.traps.add_child(dynamite)
				game._map.traps.get_child(0)._fire()
				get_tree().paused = false
				await _wait(0.35)
		var image := get_viewport().get_texture().get_image()
		if get_viewport().use_hdr_2d: # the HDR buffer is linear
			image.convert(Image.FORMAT_RGBA8)
			image.linear_to_srgb()
		image.save_png("%s/%s.png" % [args[0], what])
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

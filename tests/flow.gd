extends Node
## Checks the game flow in real time: godot --headless res://tests/flow.tscn -- death|chapter|ending|ammo|pause

var _failed := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Global.save_enabled = false
	reparent.call_deferred(get_tree().root)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = null
	Global.difficulty = 3
	for test in OS.get_cmdline_user_args():
		await call("_test_" + test)
	get_tree().quit(_failed)


func _start(map: int, lifes := 3) -> Node:
	Global.player_current_lifes = lifes
	Global.current_map = map
	get_tree().change_scene_to_file("res://Game/Game.tscn")
	await get_tree().scene_changed
	return await _started()


func _started() -> Node:
	while not (get_tree().current_scene is Node2D and get_tree().current_scene.game_started):
		await get_tree().process_frame
	return get_tree().current_scene


func _scene(file: String, seconds := 12.0) -> bool:
	var until := Time.get_ticks_msec() + seconds * 1000
	while Time.get_ticks_msec() < until:
		var scene := get_tree().current_scene
		if scene != null and scene.scene_file_path.ends_with(file):
			return true
		await get_tree().process_frame
	return false


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["OK  " if ok else "FAIL", what])
	_failed += int(not ok)


func _clear(game: Node) -> void:
	for enemy in game._map.enemies.get_children():
		enemy.hurt(99)
	await get_tree().create_timer(0.3).timeout
	game.player.global_position = game._map.exit.global_position + Vector2(0, 10)


func _test_death() -> void:
	await _start(4, 2) # just stand there until the enemies arrive
	await get_tree().scene_changed
	_check("death costs one life", Global.player_current_lifes == 1)
	_check("map restarts", (await _started())._map.name == "Map_4")
	_check("last life leads to the menu", await _scene("MainMenu.tscn", 20.0))


func _test_chapter() -> void:
	await _clear(await _start(12))
	await get_tree().create_timer(2.0).timeout
	_check("next map follows", (await _started())._map.name == "Map_13")
	await _clear(get_tree().current_scene)
	_check("chapter story is shown", await _scene("Story.tscn"))
	_press("ui_cancel")
	_check("skipping leads to map 14", await _scene("Game.tscn") and (await _started())._map.name == "Map_14")


func _test_ending() -> void:
	await _clear(await _start(21))
	_check("ending is shown", await _scene("Story.tscn") and Global.story == "ending")
	for i in 5:
		await get_tree().create_timer(1.8).timeout
		_press("ui_accept")
	_check("ending leads to the menu", await _scene("MainMenu.tscn"))


func _test_ammo() -> void:
	var game := await _start(7)
	for chest in game._map.items.get_children():
		if chest != game._map.exit:
			chest.queue_free()
	await get_tree().process_frame
	game.player.hurtbox_shape.disabled = true
	game._map.enemies.get_child(0).hurt(1)
	await get_tree().create_timer(0.2).timeout
	_check("ammo is respawned on Normal", game._map.items.get_child_count() == 2)
	for chest in game._map.items.get_children():
		if chest != game._map.exit:
			chest.queue_free()
	await get_tree().process_frame
	Global.difficulty = 4
	Global.player_items.clear()
	game._map.enemies.get_child(0).hurt(1)
	await get_tree().scene_changed
	_check("no ammo on Hard costs one life", Global.player_current_lifes == 2)


func _test_pause() -> void:
	var game := await _start(5)
	game.player.hurtbox_shape.disabled = true
	_press("ui_cancel")
	await get_tree().create_timer(0.2).timeout
	_check("pause stops the game", get_tree().paused and game.pause_menu.visible)
	game.get_node("CanvasLayer/PauseMenu/Panel/VBox/Continue").pressed.emit()
	await get_tree().create_timer(0.2).timeout
	_check("continue resumes", not get_tree().paused and not game.pause_menu.visible)
	Input.action_press("ui_right")
	await get_tree().create_timer(0.4).timeout
	Global.add_item_to_player("bear_trap")
	_press("ui_item_2")
	await get_tree().create_timer(0.2).timeout
	Input.action_release("ui_right")
	var trap: Node2D = game._map.traps.get_children().back()
	_check("item drops behind the hero", trap.name.begins_with("BaerTrap") and trap.global_position.x < game.player.global_position.x - 30)
	_check("item is used up", not Global.has_player_item("bear_trap"))


func _press(action: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().create_timer(0.06).timeout

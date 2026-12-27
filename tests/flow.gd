extends Node
## Checks the game flow in real time: godot --headless res://tests/flow.tscn -- death|chapter|ending|ammo|pause|easy|refill|slime|mimic|wraith|golem|imp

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


func _hunters(game: Node) -> int:
	return game._map.enemies.get_children().filter(func(e: Node) -> bool: return not e.is_dead and not e.asleep).size()


func _test_easy() -> void:
	Global.difficulty = 1
	Global.defeats = 0
	var game := await _start(10, 4)
	_check("two of five hunt on Easy", _hunters(game) == 2)
	var hunter: Node2D = game._map.enemies.get_children().filter(func(e: Node) -> bool: return not e.asleep)[0]
	hunter.global_position = game.player.global_position + Vector2(30, 0)
	await get_tree().create_timer(0.8).timeout
	_check("a hit costs a heart only", Global.player_current_lifes == 3 and not game.player.is_dead)
	_check("the hunter is thrown back", hunter.global_position.distance_to(game.player.global_position) > 60)
	hunter.hurt(99)
	await get_tree().create_timer(4.0).timeout
	_check("a sleeper takes over", _hunters(game) >= 2)
	var speed: float = game._map.enemies.get_children().back().max_speed
	await get_tree().scene_changed # stand still until all hearts are gone
	game = await _started()
	_check("same map with full hearts, no game over", game._map.name == "Map_10" and Global.player_current_lifes == 4)
	_check("enemies are slower after a defeat", game._map.enemies.get_children().back().max_speed < speed)
	Global.add_item_to_player("dynamite")
	var before: int = Global.player_items.dynamite
	game.player.add_item("dynamite")
	_check("chests hold two items", Global.player_items.dynamite == before + 2)
	Global.difficulty = 3


func _test_refill() -> void:
	var game := await _start(10, 1)
	_check("four of five hunt on Normal", _hunters(game) == 4)
	await _clear(game)
	await get_tree().create_timer(2.0).timeout
	await _started()
	_check("hearts are refilled on Normal", Global.player_current_lifes == 3)
	Global.difficulty = 4
	game = await _start(10, 1)
	_check("all hunt on Hard", _hunters(game) == 5)
	await _clear(game)
	await get_tree().create_timer(2.0).timeout
	await _started()
	_check("no refill on Hard", Global.player_current_lifes == 1)
	Global.difficulty = 3


## A map with a sheltered hero and only the wanted enemies left.
func _arena(map: int, keep: String) -> Node:
	var game := await _start(map)
	game.player.hurtbox_shape.disabled = true
	for enemy in game._map.enemies.get_children():
		if not enemy.name.begins_with(keep):
			enemy.free()
	return game


func _alive(game: Node) -> int:
	return game._map.get_alive_enemies("enemy")


func _drop(game: Node, item: String, at: Vector2) -> void:
	var trap: Node2D = game.DROPPABLE[item].instantiate()
	trap.position = game._map.traps.to_local(at - Vector2(9, 10))
	game._map.traps.add_child(trap)


func _seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _test_slime() -> void:
	var game := await _arena(8, "Slime")
	var slime: Node2D = game._map.enemies.get_child(0)
	_check("third slot holds salt", Global.get_item_slots()[2] == "salt")
	slime.hurt(1, "spike")
	await _seconds(0.7)
	_check("a struck slime splits in two", _alive(game) == 2)
	_check("the exit stays closed meanwhile", game._map.exit.position == game._map.HIDDEN)
	for enemy in game._map.enemies.get_children():
		if not enemy.is_dead:
			_drop(game, "salt", enemy.global_position)
	await _seconds(0.5)
	_check("salt finishes the small ones", _alive(game) == 0)
	_check("then the exit opens", game._map.exit.position != game._map.HIDDEN)
	game = await _arena(8, "Slime")
	_drop(game, "salt", game._map.enemies.get_child(0).global_position)
	await _seconds(0.5)
	_check("salt does not split a slime", _alive(game) == 0)


func _test_mimic() -> void:
	var game := await _arena(7, "Mimic")
	var mimic: Node2D = game._map.enemies.get_child(0)
	var chests: int = game._map.items.get_child_count()
	await _seconds(2.0)
	_check("a mimic does not join the hunt", mimic.asleep)
	game.player.global_position = mimic.global_position + Vector2(40, 0)
	await _seconds(0.2)
	_check("it wakes up next to the hero", not mimic.asleep)
	mimic.hurt(1, "blast")
	await _seconds(0.3)
	_check("and leaves a real chest", _alive(game) == 0 and game._map.items.get_child_count() == chests + 1)


func _test_wraith() -> void:
	var game := await _arena(16, "Wraith")
	var wraiths: Array = game._map.enemies.get_children()
	for kind in ["fire", "blast", "spike", "pit"]:
		wraiths[0].hurt(9, kind)
	_check("only light hurts a wraith", _alive(game) == 2)
	_drop(game, "flare", wraiths[0].global_position)
	await _seconds(0.8)
	_check("a flare banishes it", wraiths[0].is_dead and not wraiths[1].is_dead)
	var lamp: Node2D = game._map.traps.get_children().filter(func(t: Node) -> bool: return t.name.begins_with("Lamp"))[0]
	wraiths[1].global_position = lamp.global_position + Vector2(60, 0)
	await _seconds(0.2)
	_check("a dark lamp does nothing", not wraiths[1].is_dead)
	game.player.global_position = lamp.global_position + Vector2(0, 8)
	await _seconds(0.3)
	_check("the hero lights it and it does", wraiths[1].is_dead)


func _test_golem() -> void:
	var game := await _arena(20, "Golem")
	var golems: Array = game._map.enemies.get_children()
	golems[0].hurt(9, "fire")
	golems[0].hurt(9, "spike")
	_check("fire and spikes do not hurt a golem", golems[0].health == 3)
	golems[0].hurt(1, "blast")
	_check("dynamite cracks it", golems[0].health == 2)
	_drop(game, "water", golems[0].global_position)
	await _seconds(0.5)
	_check("water stops it", golems[0].is_dead and not golems[1].is_dead)
	for item in game._map.items.get_children():
		if item != game._map.exit:
			item.free()
	for trap in game._map.traps.get_children():
		trap.free()
	Global.player_items.clear()
	await _seconds(1.4)
	_check("new water appears when all is used up", Global.has_player_item("water")) # the hero stands where the chest appears


func _test_imp() -> void:
	var game := await _arena(18, "")
	var enemies: Array = game._map.enemies.get_children()
	var imp: Node2D = enemies.filter(func(e: Node) -> bool: return e.name.begins_with("Imp"))[0]
	var golem: Node2D = enemies.filter(func(e: Node) -> bool: return e.name.begins_with("Golem"))[0]
	imp.wake()
	imp.global_position = game.player.global_position + Vector2(30, 0)
	golem.global_position = imp.global_position + Vector2(40, 0)
	await _seconds(0.4)
	_check("an imp lights its fuse first", not imp.is_dead and imp._fuse > 0.0)
	golem.global_position = imp.global_position + Vector2(40, 0)
	await _seconds(0.9)
	_check("then it blows up", imp.is_dead)
	_check("and takes others along", golem.health == 1)
	_check("a sheltered hero is spared", not game.player.is_dead)
	game = await _arena(18, "Imp")
	game.player.hurtbox_shape.disabled = false
	imp = game._map.enemies.get_child(0)
	imp.wake()
	imp.global_position = game.player.global_position + Vector2(30, 0)
	await _seconds(2.0)
	_check("a hero standing next to it is not", game.player.is_dead)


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

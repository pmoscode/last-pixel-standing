extends Node
## A bot plays maps from start to exit, using only the regular input actions.
##   godot --headless --fixed-fps 60 res://tests/playthrough.tscn -- 1 2 3 ...
## The hero is invulnerable: this proves that every enemy, item and exit can be
## reached and that the traps work, not that the bot is a good player.
## "d0" to "d5" set the difficulty for the maps that follow, "mortal" lets the bot die:
## it then shows how forgiving the difficulties are compared to each other.

const LIMIT := 60 * 1200 # frames per map, the maze of map 11 takes about 650 seconds

var _grid: AStarGrid2D
var _game: Node
var _map: Node2D
var _player: CharacterBody2D
var _finished := false
var _retreat := Vector2.ZERO
var _lure := Vector2.ZERO
var _lure_until := 0
var _on_bait := false # stand right on it, the enemies run straight at the hero
var _fetching := false # on the way back to an enemy that got stuck behind a wall
var _difficulty := 2
var _mortal := false
var _touches := 0 # how often a mortal hero would have been hit by an enemy
var _touch_pause := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Global.save_enabled = false
	reparent.call_deferred(get_tree().root)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = null
	var failed := 0
	for arg in OS.get_cmdline_user_args():
		if arg == "mortal":
			_mortal = true
		elif arg.begins_with("d"):
			_difficulty = int(arg)
		elif not await _play(int(arg)):
			failed += 1
	get_tree().quit(failed)


func _play(number: int) -> bool:
	Global.difficulty = _difficulty
	Global.defeats = 0
	_touches = 0
	Global.init_player_current_lifes()
	Global.player_items.clear()
	Global.preselected_map = number
	_finished = false
	_lure = Vector2.ZERO
	_fetching = false
	_lure_until = 0
	get_tree().change_scene_to_file("res://Game/Game.tscn")
	await get_tree().scene_changed
	_game = get_tree().current_scene
	_map = _game._map
	_player = _game.player
	_player.hurtbox_shape.disabled = not _mortal
	_map.map_finished.connect(func() -> void: _finished = true)
	while not _game.game_started:
		await get_tree().physics_frame
	for i in 4: # let the physics server wake up after the countdown
		await get_tree().physics_frame
	_build_grid()
	var exit_at: Vector2 = _map.to_global(_map.items.position + _map._exit_origin) + Vector2(0, 6)
	print("map %2d  exit reachable: %s, chests reachable: %s" % [number, _reachable(exit_at),
		_map.items.get_children().all(func(i: Node2D) -> bool: return i == _map.exit or not i.has_node("Glow") or _reachable(i.global_position))])
	var frames := 0
	while not _finished and frames < LIMIT and not _player.is_dead:
		_step(frames)
		_count_touches()
		await get_tree().physics_frame
		frames += 1
	_release()
	var alive: int = _map.get_alive_enemies("enemy")
	print("map %2d  %-16s %s  %5.1fs  enemies left %d  touched %d" % [
		number, _map.map_name, "OK  " if _finished else "FAIL", frames / 60.0, alive, _touches])
	if not _finished:
		print("       hero %s dead %s items %s, exit %s, enemies %s" % [
			"%s v%s started %s paused %s state %s path %d" % [_player.global_position.round(), _player.velocity.round(),
				_game.game_started, get_tree().paused, _player.state, _path(_map.exit.global_position + Vector2(0, 6)).size()], _player.is_dead, Global.player_items, _map.exit.global_position.round(),
			_map.enemies.get_children().map(func(e: Node2D) -> String: return "%s%s" % [e.name, e.global_position.round()])])
	if not _finished:
		print("       chests %s, armed traps %s" % [
			_map.items.get_children().filter(func(i: Node) -> bool: return i != _map.exit).map(func(i: Node2D) -> String: return "%s%s" % [i.weapon_type, i.global_position.round()]),
			_map.traps.get_children().filter(func(t: Node) -> bool: return t.has_method("trap_is_active") and t.trap_is_active()).map(func(t: Node2D) -> String: return "%s%s" % [t.kind, t.global_position.round()])])
	return _finished


func _count_touches() -> void:
	_touch_pause -= 1
	if _touch_pause > 0:
		return
	for enemy in _map.enemies.get_children():
		if not enemy.is_dead and enemy.global_position.distance_to(_player.global_position) < 20:
			_touches += 1
			_touch_pause = 120
			return


func _build_grid() -> void:
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(-4, -4, 90, 70)
	_grid.cell_size = Vector2(32, 32)
	_grid.offset = _map.get_node("Skin").global_position + Vector2(16, 20)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var space := _player.get_world_2d().direct_space_state
	var query := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 12)
	query.shape = shape
	query.collision_mask = 1
	for y in range(-4, 66):
		for x in range(-4, 86):
			query.transform = Transform2D(0, _grid.get_point_position(Vector2i(x, y)) + Vector2(0, -5))
			_grid.set_point_solid(Vector2i(x, y), not space.intersect_shape(query, 1).is_empty())


func _cell(at: Vector2) -> Vector2i:
	return Vector2i(((at - _grid.offset) / 32.0).round())


func _step(frame: int) -> void:
	_expire_sounds()
	var enemies: Array = _map.enemies.get_children().filter(func(e: Node) -> bool: return not e.is_dead)
	if enemies.is_empty():
		_walk(_map.exit.global_position + Vector2(0, 6))
		return
	var here := _player.global_position
	var hunters := enemies.filter(func(e: Node) -> bool: return not e.asleep)
	var enemy := _shortest_walk(enemies if hunters.is_empty() else hunters)
	var slots := Global.get_item_slots()
	slots.reverse() # the special weapon first
	var useful := slots.filter(func(i: String) -> bool:
		return Global.has_player_item(i) and enemy.is_hurt_by(Global.ITEM_KIND[i]))
	var armed := not useful.is_empty()
	var chests: Array = _map.items.get_children().filter(func(i: Node) -> bool:
		return i.has_node("Glow") and i.sprite.visible and _reachable(i.global_position))
	if not chests.is_empty() and (not armed or frame % 1200 < 700):
		_walk(_shortest_walk(chests).global_position)
		return
	# drop something in front of a pursuer, but not with a wall in between
	var distance := here.distance_to(enemy.global_position)
	var walk := _walk_length(enemy.global_position)
	var apart := walk < INF and walk > distance * 1.5 + 80
	if _player.velocity.length() > 80 and distance < 110 and not apart and frame % 20 == 0 \
			and _player.velocity.dot(enemy.global_position - here) < 0:
		var item := "ui_item_%d" % (Global.get_item_slots().find(useful[0] if armed else "bear_trap") + 1)
		Input.action_press(item)
		await get_tree().physics_frame
		Input.action_release(item)
	if enemy.asleep and _reachable(enemy.global_position):
		_walk(enemy.global_position)
		return
	# enemies run straight at the hero and get stuck in mazes and niches: pick them up again
	_fetching = apart or walk > 500 or (_fetching and walk > 100)
	if _fetching:
		_walk(enemy.global_position)
		return
	# otherwise pull the enemies back and forth across a fixed trap
	var traps: Array = _map.traps.get_children().filter(func(t: Node) -> bool:
		return (not t.has_method("trap_is_active") and enemy.is_hurt_by(t.kind)) and _reachable(t.global_position + Vector2(0, 16)))
	var baits: Array = (_map.traps.get_children() + _map.items.get_children()).filter(func(t: Node) -> bool:
		return t.get("kind") != null and enemy.is_hurt_by(t.kind) \
			and (not t.has_method("trap_is_active") or t.trap_is_active()))
	if not baits.is_empty() and not armed and (frame % 1800 < 900 or traps.is_empty()):
		if frame > _lure_until or _lure == Vector2.ZERO or (here.distance_to(_lure) < 20 and not _on_bait):
			_on_bait = not _mortal and randf() < 0.7
			if _on_bait:
				_lure = _center(_shortest_walk(baits))
			else:
				var bait: Node2D = baits.pick_random()
				_lure = _open_near(bait.global_position + enemy.global_position.direction_to(bait.global_position) * randf_range(40, 140))
			_lure_until = frame + maxi(360, int(_walk_length(_lure))) # twice the time it takes
		_walk(_lure)
	elif not traps.is_empty() and not armed:
		var trap := _shortest_walk(traps)
		var cycle := (frame / 150) % 4
		var side: Vector2 = Vector2(0, 16) if cycle % 2 == 0 else [Vector2(130, 40), Vector2(-130, 40)][cycle / 2]
		_walk(trap.global_position + side)
	elif armed and distance > 170 and _reachable(enemy.global_position):
		_walk(enemy.global_position)
	else:
		if frame % 90 == 0 or here.distance_to(_retreat) < 30:
			_retreat = _far_from(enemy.global_position)
		_walk(_retreat)


## Sounds play in real time, but the simulation runs many times faster.
func _expire_sounds() -> void:
	for node in _map.enemies.get_children() + _map.items.get_children():
		if node.get("is_dead") == true or (node.has_node("Glow") and not node.sprite.visible):
			node.set_meta("age", node.get_meta("age", 0) + 1)
			if node.get_meta("age") == 45:
				node.queue_free()


## Where to go next. The distance as the crow flies would let the bot turn back and forth
## between two goals in a maze, because the other one gets closer behind a wall.
func _shortest_walk(nodes: Array) -> Node2D:
	var best: Node2D = nodes[0]
	var shortest := INF
	for node: Node2D in nodes:
		var length := _walk_length(node.global_position)
		if length < shortest:
			shortest = length
			best = node
	return best


## Where the feet have to be to set it off: the origin of a trap is its upper left corner.
func _center(trap: Node2D) -> Vector2:
	var shapes := trap.find_children("*", "CollisionShape2D", true, false)
	return trap.global_position if shapes.is_empty() else shapes[0].global_position + Vector2(0, 4)


func _walk_length(at: Vector2) -> float:
	var path := _path(at)
	if path.is_empty():
		return INF
	var length := path[-1].distance_to(at)
	for i in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	return length


func _open_near(at: Vector2) -> Vector2:
	var best := _player.global_position
	for y in _grid.region.size.y:
		for x in _grid.region.size.x:
			var cell := _grid.region.position + Vector2i(x, y)
			var point := _grid.get_point_position(cell)
			if not _grid.is_point_solid(cell) and point.distance_to(at) < best.distance_to(at) and _reachable(point):
				best = point
	return best


func _far_from(danger: Vector2) -> Vector2:
	var best := _player.global_position
	var score := -INF
	for i in 30:
		var at := _player.global_position + Vector2.from_angle(randf() * TAU) * randf_range(80, 260)
		if _grid.region.has_point(_cell(at)) and not _grid.is_point_solid(_cell(at)) and _reachable(at):
			var s := at.distance_to(danger) + randf() * 60
			if s > score:
				score = s
				best = at
	return best


## Whoever leans against a wall stands on a blocked cell: take the closest free one next to it.
func _free_cell(at: Vector2) -> Vector2i:
	var cell := _cell(at)
	if not _grid.region.has_point(cell) or not _grid.is_point_solid(cell):
		return cell
	var best := cell
	var closest := 40.0
	for y in range(-1, 2):
		for x in range(-1, 2):
			var next := cell + Vector2i(x, y)
			if _grid.region.has_point(next) and not _grid.is_point_solid(next):
				var distance := _grid.get_point_position(next).distance_to(at)
				if distance < closest:
					closest = distance
					best = next
	return best


func _path(at: Vector2) -> PackedVector2Array:
	var from := _cell(_player.global_position)
	var to := _free_cell(at)
	if not _grid.region.has_point(from) or not _grid.region.has_point(to):
		return []
	return _grid.get_point_path(from, to, true)


func _reachable(at: Vector2) -> bool:
	var path := _path(at)
	return not path.is_empty() and path[-1].distance_to(at) < 40


func _walk(at: Vector2) -> void:
	_release()
	var path := _path(at)
	var next := at if path.size() < 2 else path[1]
	var dir := (next - _player.global_position)
	if dir.length() < 3:
		return
	dir = dir.normalized()
	Input.action_press("ui_right" if dir.x > 0 else "ui_left", absf(dir.x))
	Input.action_press("ui_down" if dir.y > 0 else "ui_up", absf(dir.y))


func _release() -> void:
	for action in ["ui_left", "ui_right", "ui_up", "ui_down"]:
		Input.action_release(action)


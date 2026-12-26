extends Node2D
## Draws a map from its logical tiles.
##
## The TileMap layers of a map only define where walls and decorations are (and
## provide the collision). This node hides them and renders the 32px biome
## artwork on top: floor, auto-tiled walls, contact shadows, light occluders,
## torches and decorations. Level design therefore stays "paint the old tiles".

const T := 32
const DIRS: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
const TorchScene := preload("res://Maps/Torch.tscn")
const ABYSS := preload("res://Maps/abyss.gdshader")
const PROPS := {
	Vector2i(7, 7): preload("res://Ressources/Biomes/prop_skull.png"),
	Vector2i(8, 6): preload("res://Ressources/Biomes/prop_bones.png"),
}
const EMBLEM := Vector2i(4, 7)
const TORCH := Vector2i(0, 9)
const TORCH_SIDE := Vector2i(1, 9)
const TORCH_OFF := Vector2i(2, 9)
const LOOK := {
	"dungeon": {"ambient": Color(0.50, 0.46, 0.62), "fire": Color(1.0, 0.62, 0.28), "abyss": Color(0.10, 0.06, 0.16), "mote": Color(0.9, 0.8, 1.0, 0.35)},
	"crypt": {"ambient": Color(0.42, 0.55, 0.62), "fire": Color(0.35, 1.0, 0.75), "abyss": Color(0.03, 0.20, 0.24), "mote": Color(0.5, 1.4, 1.1, 0.45)},
	"forge": {"ambient": Color(0.60, 0.46, 0.46), "fire": Color(1.0, 0.45, 0.15), "abyss": Color(0.95, 0.22, 0.03), "mote": Color(2.2, 0.9, 0.25, 0.8)},
}

var _solid := {}
var _props := {}
var _floor := {}


func _ready() -> void:
	var map := get_parent()
	var biome: String = map.biome
	var walls: TileMapLayer = map.get_node("TileMap")
	var overlay: TileMapLayer = map.get_node("TileMap_overlay")
	position = walls.position
	_read(walls)
	_read(overlay)
	_flood(_cell_of(map.get_node("PlayerMarker")))
	for group in ["Enemies", "Items", "Traps"]: # rooms the hero cannot enter
		for node: Node2D in map.get_node(group).get_children():
			var cell := _cell_of(node)
			if not _solid.has(cell) and node.name != "Exit":
				_flood(cell)
	walls.hide()
	overlay.hide()

	$Ambient.color = LOOK[biome].ambient
	_paint(biome)
	_add_occluders()
	_add_abyss(biome)
	_decorate(overlay, biome)
	_setup_motes(LOOK[biome].mote)


func _read(layer: TileMapLayer) -> void:
	for cell in layer.get_used_cells():
		var id := layer.get_cell_atlas_coords(cell)
		if PROPS.has(id):
			_props[cell] = id
		elif layer.get_cell_tile_data(cell).get_collision_polygons_count(0) > 0:
			_solid[cell] = true


func _cell_of(node: Node2D) -> Vector2i:
	return Vector2i(((node.position + node.get_parent().position * int(node.get_parent() != get_parent()) - position) / T).floor())


## Everything connected to the start cell is floor.
func _flood(start: Vector2i) -> void:
	var open: Array[Vector2i] = [start]
	_floor[start] = true
	while not open.is_empty() and _floor.size() < 8000:
		var cell: Vector2i = open.pop_back()
		for i in range(0, 8, 2):
			var next := cell + DIRS[i]
			if not _solid.has(next) and not _floor.has(next):
				_floor[next] = true
				open.append(next)


func _paint(biome: String) -> void:
	var path := "res://Ressources/Biomes/%s" % biome
	var ground := _layer(_lit(path + "_floor"), 0)
	var shade := _layer(load("res://Ressources/Biomes/shade.png"), 0)
	var wall := _layer(_lit(path + "_wall"), 0)
	var edge := _layer(load("res://Ressources/Biomes/edge.png"), 0)
	for cell: Vector2i in _floor:
		ground.set_cell(cell, 0, Vector2i(posmod(cell.x, 8), posmod(cell.y, 8)))
		var mask := _mask(cell, [0, 6, 2, 7], func(c: Vector2i) -> bool: return not _floor.has(c))
		if mask > 0:
			shade.set_cell(cell, 0, Vector2i(mask, 0))
		for dir in DIRS:
			var next := cell + dir
			if not _floor.has(next) and wall.get_cell_source_id(next) == -1:
				var tile := _mask(next, range(8), func(c: Vector2i) -> bool: return _floor.has(c))
				wall.set_cell(next, 0, Vector2i(tile % 16, tile / 16))
	for cell in wall.get_used_cells():
		var mask := _mask(cell, [0, 2, 4, 6], func(c: Vector2i) -> bool:
			return not _floor.has(c) and wall.get_cell_source_id(c) == -1)
		if mask > 0:
			edge.set_cell(cell, 0, Vector2i(mask, 0))


func _mask(cell: Vector2i, dirs: Array, test: Callable) -> int:
	var mask := 0
	for i in dirs.size():
		if test.call(cell + DIRS[dirs[i]]):
			mask |= 1 << i
	return mask


func _lit(path: String) -> CanvasTexture:
	var texture := CanvasTexture.new()
	texture.diffuse_texture = load(path + ".png")
	texture.normal_texture = load(path + "_n.png")
	return texture


func _layer(texture: Texture2D, z: int) -> TileMapLayer:
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(T, T)
	@warning_ignore("integer_division")
	var grid := Vector2i(texture.get_width() / T, texture.get_height() / T)
	for y in grid.y:
		for x in grid.x:
			source.create_tile(Vector2i(x, y))
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(T, T)
	tiles.add_source(source, 0)
	var layer := TileMapLayer.new()
	layer.tile_set = tiles
	layer.z_index = z
	layer.rendering_quadrant_size = 8 # keeps the number of lights per canvas item low
	layer.collision_enabled = false
	add_child(layer)
	return layer


## Walls block the hero's light. Front faces stay lit, so only their top casts a shadow.
func _add_occluders() -> void:
	var done := {}
	for cell: Vector2i in _floor:
		for dir in DIRS:
			var wall := cell + dir
			if _floor.has(wall) or done.has(wall):
				continue
			var front := _floor.has(wall + Vector2i.DOWN)
			var last := wall
			while _is_wall_row(last + Vector2i.RIGHT, front) and not done.has(last + Vector2i.RIGHT):
				last.x += 1
			while _is_wall_row(wall + Vector2i.LEFT, front) and not done.has(wall + Vector2i.LEFT):
				wall.x -= 1
			for x in range(wall.x, last.x + 1):
				done[Vector2i(x, wall.y)] = true
			_occluder(Rect2(Vector2(wall) * T, Vector2((last.x - wall.x + 1) * T, 8 if front else T)).grow(-1))


func _is_wall_row(cell: Vector2i, front: bool) -> bool:
	if _floor.has(cell) or _floor.has(cell + Vector2i.DOWN) != front:
		return false
	return DIRS.any(func(dir: Vector2i) -> bool: return _floor.has(cell + dir))


func _occluder(rect: Rect2) -> void:
	var shape := OccluderPolygon2D.new()
	shape.cull_mode = OccluderPolygon2D.CULL_DISABLED
	shape.polygon = PackedVector2Array([
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	var occluder := LightOccluder2D.new()
	occluder.occluder = shape
	add_child(occluder)


func _add_abyss(biome: String) -> void:
	var material_ := ShaderMaterial.new()
	material_.shader = ABYSS
	material_.set_shader_parameter("tint", LOOK[biome].abyss)
	material_.set_shader_parameter("mode", LOOK.keys().find(biome))
	$Abyss.material = material_


func _bounds() -> Rect2:
	var bounds := Rect2()
	for cell: Vector2i in _floor:
		var rect := Rect2(Vector2(cell) * T, Vector2(T, T))
		bounds = rect if bounds.size == Vector2.ZERO else bounds.merge(rect)
	return bounds


func _decorate(overlay: TileMapLayer, biome: String) -> void:
	for cell: Vector2i in _props:
		_sprite(PROPS[_props[cell]], cell)
	var banner: Texture2D = load("res://Ressources/Biomes/banner_%s.png" % biome)
	for cell in overlay.get_used_cells():
		var id := overlay.get_cell_atlas_coords(cell)
		if id == EMBLEM:
			_sprite(banner, cell)
		elif id in [TORCH, TORCH_SIDE, TORCH_OFF]:
			var torch := TorchScene.instantiate()
			torch.position = Vector2(cell * T) + Vector2(4 if id == TORCH_SIDE else 16, 18)
			torch.color = LOOK[biome].fire
			torch.lit = id != TORCH_OFF
			add_child(torch)


func _sprite(texture: Texture2D, cell: Vector2i) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.position = Vector2(cell * T) + Vector2(16, 16)
	add_child(sprite)


func _setup_motes(color: Color) -> void:
	var bounds := _bounds()
	var motes: CPUParticles2D = $Motes
	motes.position = bounds.get_center()
	motes.emission_rect_extents = bounds.size / 2.0
	motes.amount = clampi(int(bounds.get_area() / 9000.0), 12, 160)
	motes.color = color
	motes.emitting = true

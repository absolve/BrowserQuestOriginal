class_name MapManager
extends Node2D
## 地图加载与渲染：解析 world_client.json，生成碰撞/高原网格，
## 用三层 TileMapLayer 分别绘制静态地面、覆盖层与高瓦（前景）。

const TILE_SIZE: int = 16
## 迁入瓦片集为原版 3 倍图集（img/3）：源瓦片边长 = 逻辑格 ×3，20 列 ×98 行。
const RENDER_SCALE: int = 3
const MAP_PATH: String = "res://data/world_client.json"
const TILESET_PATH: String = "res://sprite/tilesheet.png"

var width: int = 0
var height: int = 0
var tilesize: int = TILE_SIZE

var _data: PackedInt32Array = PackedInt32Array()
## 每个格子按数据顺序保存全部瓦片 gid（原版数组可含 2~5 个元素，逐元素分层绘制）。
var _cells: Array = []
var _collision: PackedByteArray = PackedByteArray()
var _plateau: PackedByteArray = PackedByteArray()
var _high: Dictionary = {}          # 1-based tile id -> true
var _animated: Dictionary = {}       # 1-based tile id -> {l, d}
var _doors: Dictionary = {}         # grid index -> door info
var _checkpoints: Array = []
var _music_areas: Array = []

var _ground: TileMapLayer
## 按数组下标分层：Godot TileMapLayer 每格只能存一张瓦，多元素格子必须各占一层。
var _static_layers: Array = []
## 高瓦（前景压实体之上）同样按下标分层，避免同格多高瓦互相覆盖。
var _high_layers: Array = []
var _high_layer: TileMapLayer
var _tileset_cols: int = 0
var _max_slot: int = 0
var _max_len: int = 1
var _anim_groups: Array = []       # {delay, timer, cells: [{cell, start, length, frame, layer}]}


func _ready() -> void:
	_load_map()
	_build_tile_layers()


func _load_map() -> void:
	if not FileAccess.file_exists(MAP_PATH):
		push_error("[Map] 地图文件不存在: " + MAP_PATH)
		return
	var f := FileAccess.open(MAP_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		push_error("[Map] 地图 JSON 解析失败")
		return

	width = int(parsed.get("width", 0))
	height = int(parsed.get("height", 0))
	tilesize = int(parsed.get("tilesize", TILE_SIZE))

	var raw_data: Array = parsed.get("data", [])
	_data.resize(raw_data.size())
	_cells.resize(raw_data.size())
	for i in raw_data.size():
		var v = raw_data[i]
		var list: Array = []
		if v is Array:
			for g in v:
				if g != null:
					list.append(int(g))
		elif v != null:
			list.append(int(v))
		_cells[i] = list
		_data[i] = list[0] if list.size() > 0 else -1
		if list.size() > _max_len:
			_max_len = list.size()

	_collision.resize(width * height)
	_plateau.resize(width * height)

	# collisions / blocking：0-based 格子索引 -> 碰撞
	for tile_index in parsed.get("collisions", []):
		_mark_collision(int(tile_index), 1)
	for tile_index in parsed.get("blocking", []):
		_mark_collision(int(tile_index), 1)

	# plateau：0-based 格子索引 -> 高原
	for tile_index in parsed.get("plateau", []):
		_set_grid(_plateau, int(tile_index), 1)

	# high：1-based 瓦片 id
	for tile_id in parsed.get("high", []):
		_high[int(tile_id)] = true

	# animated：键为 1-based 瓦片 id
	var animated_raw: Dictionary = parsed.get("animated", {})
	for key in animated_raw:
		_animated[int(key)] = animated_raw[key]

	# 门
	for door in parsed.get("doors", []):
		var idx := _grid_index(int(door.get("x", 0)), int(door.get("y", 0)))
		_doors[idx] = {
			"x": int(door.get("tx", 0)), "y": int(door.get("ty", 0)),
			"orientation": _orientation_from_char(String(door.get("to", "d"))),
			"camera_x": int(door.get("tcx", 0)), "camera_y": int(door.get("tcy", 0)),
			"portal": bool(door.get("p", 0)),
		}

	_checkpoints = parsed.get("checkpoints", [])
	_music_areas = parsed.get("musicAreas", [])
	print("[Map] 加载完成 %dx%d, 瓦片 %d" % [width, height, _data.size()])


func _orientation_from_char(c: String) -> int:
	match c:
		"u": return Types.Orientations.UP
		"l": return Types.Orientations.LEFT
		"r": return Types.Orientations.RIGHT
		_: return Types.Orientations.DOWN


func _mark_collision(tile_index: int, value: int) -> void:
	_set_grid(_collision, tile_index, value)


func _set_grid(grid: PackedByteArray, tile_index: int, value: int) -> void:
	if tile_index >= 0 and tile_index < grid.size():
		grid[tile_index] = value


func _grid_index(x: int, y: int) -> int:
	return y * width + x


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and x < width and y >= 0 and y < height


func is_colliding(x: int, y: int) -> bool:
	if not in_bounds(x, y):
		return true
	return _collision[_grid_index(x, y)] == 1


func is_plateau(x: int, y: int) -> bool:
	if not in_bounds(x, y):
		return false
	return _plateau[_grid_index(x, y)] == 1


func tile_id_at(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return -1
	var idx := _grid_index(x, y)
	if idx >= _data.size():
		return -1
	return _data[idx]


func get_door(x: int, y: int) -> Dictionary:
	return _doors.get(_grid_index(x, y), {})


## 返回包含该格子的检查点（含 id/x/y/w/h），无则空字典。
func get_checkpoint_at(x: int, y: int) -> Dictionary:
	for cp in _checkpoints:
		var cx: int = int(cp.get("x", 0))
		var cy: int = int(cp.get("y", 0))
		var cw: int = int(cp.get("w", 0))
		var ch: int = int(cp.get("h", 0))
		if x >= cx and x < cx + cw and y >= cy and y < cy + ch:
			return cp
	return {}


## 返回该格子所在音乐区 id（forest/village/cave/...），无则空字符串。
func get_music_at(x: int, y: int) -> String:
	for area in _music_areas:
		var ax: int = int(area.get("x", 0))
		var ay: int = int(area.get("y", 0))
		var aw: int = int(area.get("w", 0))
		var ah: int = int(area.get("h", 0))
		if x >= ax and x < ax + aw and y >= ay and y < ay + ah:
			return String(area.get("id", ""))
	return ""


func is_high_tile(id: int) -> bool:
	return _high.has(id)


func is_animated_tile(id: int) -> bool:
	return _animated.has(id)


# ---------- 瓦片渲染 ----------

func _build_tile_layers() -> void:
	var tileset_texture: Texture2D = load(TILESET_PATH)
	if tileset_texture == null:
		push_error("[Map] 瓦片集加载失败: " + TILESET_PATH)
		return
	var src_tile: int = tilesize * RENDER_SCALE
	_tileset_cols = tileset_texture.get_width() / src_tile

	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(src_tile, src_tile)
	var atlas_rows: int = tileset_texture.get_height() / src_tile
	_max_slot = _tileset_cols * atlas_rows
	var atlas := TileSetAtlasSource.new()
	atlas.texture = tileset_texture
	atlas.texture_region_size = Vector2i(src_tile, src_tile)
	tile_set.add_source(atlas, 0)

	# Godot 4 图集坐标需显式注册为瓦片，否则 set_cell 写入的格子 has_tile=false、不渲染。
	for cx in _tileset_cols:
		for cy in atlas_rows:
			atlas.create_tile(Vector2i(cx, cy))

	# Godot 每格每层只能存一张瓦；按数组下标 j 各建一层，保留同格叠放的全部元素。
	_static_layers.clear()
	for li in _max_len:
		var layer := TileMapLayer.new()
		layer.tile_set = tile_set
		layer.name = "StaticLayer%d" % li
		add_child(layer)
		_static_layers.append(layer)
	_ground = _static_layers[0]

	_high_layers.clear()
	for li in _max_len:
		var hl := TileMapLayer.new()
		hl.tile_set = tile_set
		hl.name = "HighLayer%d" % li
		# 原版高瓦在实体之后绘制（前景压在实体之上），同格多高瓦按下标顺序抬高层级。
		hl.z_index = 1000 + li
		add_child(hl)
		_high_layers.append(hl)
	_high_layer = _high_layers[0]

	for y in height:
		for x in width:
			var idx := _grid_index(x, y)
			if idx >= _cells.size():
				continue
			var list: Array = _cells[idx]
			for j in list.size():
				_classify_tile(Vector2i(x, y), int(list[j]), j)


func _classify_tile(cell: Vector2i, id: int, j: int) -> void:
	# gid 0 / 负数为空格，越界槽位直接丢弃，避免被渲染成灰块或错位图块。
	if id <= 0 or id > _max_slot:
		return
	if is_animated_tile(id):
		_register_animated_cell(cell, id, j)
		return
	if is_high_tile(id):
		_high_layers[j].set_cell(cell, 0, _atlas(id))
	else:
		_static_layers[j].set_cell(cell, 0, _atlas(id))


## 地图数据为 1-based Tiled gid，图集 0 基槽位 = gid - 1；gid 0 表示空单元格。
func _atlas(id: int) -> Vector2i:
	if id <= 0:
		return Vector2i(-1, -1)
	var slot := id - 1
	return Vector2i(slot % _tileset_cols, slot / _tileset_cols)


func _register_animated_cell(cell: Vector2i, id: int, j: int) -> void:
	if id <= 0 or id > _max_slot:
		return
	var anim: Dictionary = _animated.get(id, {})
	var length: int = int(anim.get("l", 1))
	var delay: float = float(anim.get("d", 100)) / 1000.0
	var layer: TileMapLayer
	if is_high_tile(id):
		layer = _high_layers[j]
	else:
		layer = _static_layers[j]
	var group: Dictionary = {}
	for g in _anim_groups:
		if float(g["delay"]) == delay:
			group = g
			break
	if group.is_empty():
		group = {"delay": delay, "timer": 0.0, "cells": []}
		_anim_groups.append(group)
	group["cells"].append({"cell": cell, "start": id, "length": length, "frame": 0, "layer": layer})
	layer.set_cell(cell, 0, _atlas(id))


func _process(delta: float) -> void:
	if _anim_groups.is_empty():
		return
	for g in _anim_groups:
		g["timer"] = float(g["timer"]) + delta
		if float(g["timer"]) < float(g["delay"]):
			continue
		g["timer"] = 0.0
		for c in g["cells"]:
			var length: int = int(c["length"])
			c["frame"] = (int(c["frame"]) + 1) % length
			var tile_id: int = int(c["start"]) + int(c["frame"])
			var layer: TileMapLayer = c["layer"]
			layer.set_cell(c["cell"], 0, _atlas(tile_id))


## 格子坐标 -> 世界像素坐标（实体锚点在格子左下偏移按精灵自身处理）。
func grid_to_world(x: int, y: int) -> Vector2:
	var px: int = tilesize * RENDER_SCALE
	return Vector2(x * px, y * px)


func world_size() -> Vector2:
	var px: int = tilesize * RENDER_SCALE
	return Vector2(width * px, height * px)

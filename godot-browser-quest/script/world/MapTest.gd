class_name MapTest
extends Node2D
## 独立地图测试场景：不连服务器、不建实体，直接加载 MapManager，
## 用 WASD/方向键平移相机、滚轮缩放、R 回到初始点，便于和原版静态页逐区对照。
## 运行：Godot --path <proj> res://scene/map_test.tscn

const PAN_SPEED: float = 520.0
const MIN_ZOOM: float = 0.4
const MAX_ZOOM: float = 2.5

## 初始定位格子（村庄检查点附近），可在编辑器里改。
@export var spawn_cell: Vector2i = Vector2i(40, 215)

var _map: MapManager
var _camera: Camera2D
var _zoom: float = 1.0
var _info: Label


func _ready() -> void:
	_map = MapManager.new()
	_map.name = "MapManager"
	add_child(_map)

	_camera = Camera2D.new()
	_camera.name = "TestCamera"
	_camera.position_smoothing_enabled = false
	add_child(_camera)
	_camera.make_current()

	var vp := get_viewport().get_visible_rect().size
	var zoom: float = minf(vp.x / (30.0 * 48.0), vp.y / (14.0 * 48.0))
	_camera.zoom = Vector2(zoom, zoom)

	var world := _map.world_size()
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(world.x)
	_camera.limit_bottom = int(world.y)

	_center_on(spawn_cell)

	_info = Label.new()
	_info.position = Vector2(12, 12)
	_info.add_theme_font_size_override("font_size", 16)
	add_child(_info)
	_refresh_info()


func _center_on(cell: Vector2i) -> void:
	var px := _map.tilesize * MapManager.RENDER_SCALE
	_camera.global_position = Vector2(cell.x * px + px / 2.0, cell.y * px + px / 2.0)


func _process(delta: float) -> void:
	if Input.is_key_pressed(KEY_R):
		_center_on(spawn_cell)
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if dir != Vector2.ZERO:
		dir = dir.normalized()
		_camera.global_position += dir * PAN_SPEED * delta / _zoom
	_refresh_info()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.get_class() == "InputEventMouseWheel":
		var scroll: float = event.vertical_scroll
		_zoom = clampf(_zoom - scroll * 0.15, MIN_ZOOM, MAX_ZOOM)
		_camera.zoom = Vector2(_zoom, _zoom)
		get_viewport().set_input_as_handled()


func _refresh_info() -> void:
	if _info == null:
		return
	var px := _map.tilesize * MapManager.RENDER_SCALE
	var cell := Vector2i(
		int(floor(_camera.global_position.x / px)),
		int(floor(_camera.global_position.y / px)))
	_info.text = "相机格子: %d,%d   缩放: %.2f   地图: %dx%d" % [cell.x, cell.y, _zoom, _map.width, _map.height]

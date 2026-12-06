extends Node2D
## 游戏主场景：组装地图、实体注册表、跟随相机、HUD，并处理本地玩家输入。

const TILE: int = 48
## 原版桌面相机视野格数（camera.gridW=30, gridH=14）。
const VIEW_TILES_X: int = 30
const VIEW_TILES_Y: int = 14
const MOVE_INTERVAL: float = 0.12
const ATTACK_INTERVAL: float = 0.5
const PICK_RADIUS: float = 16.0
const WALK_HOVER_COLOR := Color(1, 1, 1, 0.5)
const BLOCK_HOVER_COLOR := Color(1, 50.0 / 255.0, 50.0 / 255.0, 0.5)

## 音乐区 -> 对应探索成就（区域近似原版地点判定）。
const REGION_ACHIEVEMENT: Dictionary = {
	"forest": "INTO_THE_WILD",
	"cave": "UNDERGROUND",
	"beach": "AT_WORLDS_END",
	"desert": "NO_MANS_LAND",
	"lavaland": "HOT_SPOT",
}

var map: MapManager
var entities: EntityManager
var camera: Camera2D
var hud: HUD

var _move_cooldown: float = 0.0
var _attack_cooldown: float = 0.0
var _move_path: Array[Vector2i] = []
var _target = null
var _hovered = null
var _loot_target = null
var _chest_target = null
## 地面目的地目标光标（target 精灵，点击寻路时显示，到达后隐藏）。
var _cursor: Sprite2D
var _cursor_data: Dictionary = {}
var _cursor_frame: int = 0
var _cursor_timer: float = 0.0
var _cursor_cell: Vector2i = Vector2i(-1, -1)
## 悬停格子描边框：可走格白色，受阻格红色（对齐原版 targetColor）。
var _hover_box: Panel
var _hover_box_style: StyleBoxFlat
var _hover_cell: Vector2i = Vector2i(-1, -1)
## 自定义鼠标指针：悬停怪物=剑、NPC=对话、物品/宝箱=拾取、地面=手。
var _pointer: Sprite2D
var _pointer_data: Dictionary = {}
var _pointer_name: String = ""
var _engaged_id: int = -1
var _talked_id: int = -1
var _aggro_timer: float = 0.0
var _aggro_sent: Dictionary = {}
var _last_checkpoint_id: int = -1
var _last_music: String = ""
var _vis_timer: float = 0.0


func _ready() -> void:
	map = MapManager.new()
	map.name = "MapManager"
	add_child(map)

	entities = EntityManager.new()
	entities.name = "EntityManager"
	entities.map = map
	add_child(entities)

	camera = Camera2D.new()
	camera.name = "MainCamera"
	# 原版相机为直接定位，无平滑飞行动画；传送/换区瞬间切到落点，避免镜头整片扫过地图。
	camera.position_smoothing_enabled = false
	# 原版桌面视野固定 30×14 格（Camera.gridW/gridH），按视口等比缩放，
	# 避免高分辨率视口把相距较远的独立房间/洞穴一并带进画面。
	_apply_camera_fov()
	add_child(camera)
	camera.make_current()

	hud = load("res://scene/hud.tscn").instantiate()
	hud.name = "HUD"
	# HUD 是屏幕空间 UI，必须放在独立 CanvasLayer，避免随相机世界变换被甩到屏外。
	var hud_layer := CanvasLayer.new()
	hud_layer.name = "HUDLayer"
	hud_layer.layer = 10
	add_child(hud_layer)
	hud_layer.add_child(hud)

	_build_cursor()
	_build_hover_box()
	_build_pointer()
	_apply_camera_limits()
	Events.welcome.connect(_on_welcome)
	Events.despawn.connect(_on_entity_gone)
	Events.destroy.connect(_on_entity_gone)

	# 欢迎事件在登录场景阶段就已触发（GameManager 已存下玩家状态），
	# 本场景切换后不会再收到 welcome，这里依据已有状态补建本地玩家。
	if GameManager.player_id != -1:
		_setup_local_player(GameManager.player_id, GameManager.player_name, GameManager.grid_x, GameManager.grid_y)
		_focus_camera_to_region()


func _apply_camera_limits() -> void:
	var size := map.world_size()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(size.x)
	camera.limit_bottom = int(size.y)


func _apply_camera_fov() -> void:
	var vp := get_viewport().get_visible_rect().size
	var zoom_x: float = vp.x / (VIEW_TILES_X * TILE)
	var zoom_y: float = vp.y / (VIEW_TILES_Y * TILE)
	var zoom: float = minf(zoom_x, zoom_y)
	camera.zoom = Vector2(zoom, zoom)


## 对齐原版 Camera.focusEntity：把相机吸附到按 (gridW-2)×(gridH-2) 对齐的区域块，
## 正常游玩不再跟随玩家居中；仅在进场、传送/换区后调用一次。
func _focus_camera_to_region() -> void:
	if camera == null:
		return
	var player = entities.get_local_player()
	if player == null:
		return
	var bw := VIEW_TILES_X - 2
	var bh := VIEW_TILES_Y - 2
	var gx: int = maxi(0, floori((player.grid_x - 1) / bw) * bw)
	var gy: int = maxi(0, floori((player.grid_y - 1) / bh) * bh)
	var view_w := VIEW_TILES_X * TILE
	var view_h := VIEW_TILES_Y * TILE
	camera.global_position = Vector2(gx * TILE + view_w / 2.0, gy * TILE + view_h / 2.0)


func _on_welcome(id: int, name: String, x: int, y: int, _hp: int) -> void:
	_setup_local_player(id, name, x, y)
	Events.notify.emit("Welcome to BrowserQuest!")


func _setup_local_player(id: int, name: String, x: int, y: int) -> void:
	# 首次进入与断线重连共用：清掉旧实体后重建本地玩家，其余实体由服务端 SPAWN/LIST 补回。
	entities.clear_all()
	_target = null
	_hovered = null
	_loot_target = null
	_chest_target = null
	_engaged_id = -1
	_talked_id = -1
	_move_path.clear()
	_aggro_sent.clear()
	_hide_cursor()
	_hide_hover_box()
	GameManager.auto_reconnect = true
	var payload := {
		"id": id, "kind": Types.Entities.WARRIOR, "category": "player",
		"x": x, "y": y, "name": name,
		"orientation": Types.Orientations.DOWN,
		"armor": GameManager.armor, "weapon": GameManager.weapon,
	}
	entities.spawn_local_player(payload)
	GameManager.register_name(id, name)
	_after_player_moved(x, y)
	_focus_camera_to_region()


func _on_entity_gone(id: int) -> void:
	_aggro_sent.erase(id)
	if _loot_target != null and _loot_target.id == id:
		_loot_target = null
	if _chest_target != null and _chest_target.id == id:
		_chest_target = null
	if _target != null and _target.id == id:
		_target = null


# ---------- 输入 ----------

func _physics_process(delta: float) -> void:
	if hud.chat_focused:
		return
	_move_cooldown -= delta
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_update_loot_target()
	_update_chest_target()

	var dir := _read_direction()
	if dir != Vector2i.ZERO:
		# 键盘输入优先，清空点击寻路队列与待交互目标
		_move_path.clear()
		_loot_target = null
		_chest_target = null
		_target = null
		_engaged_id = -1
		_talked_id = -1
		_hide_cursor()
		_hide_hover_box()
		if _move_cooldown <= 0.0 and _try_move(dir):
			_move_cooldown = MOVE_INTERVAL
		return

	if _move_cooldown > 0.0:
		return

	var player = entities.get_local_player()
	if player == null:
		return

	if _move_path.is_empty():
		# 普通地面寻路到达（或受阻断路）后收起目的地光标；拾取/开箱由各自更新流程隐藏。
		if _loot_target == null and _chest_target == null and _cursor != null and _cursor.visible:
			_hide_cursor()
		_engage_target()
		return

	var next := _move_path[0]
	var step := Vector2i(signi(next.x - player.grid_x), signi(next.y - player.grid_y))
	if _try_move(step):
		_move_path.pop_front()
		_move_cooldown = MOVE_INTERVAL
	else:
		_move_path.clear()
		_hide_cursor()
		_hide_hover_box()


## 持续追击/攻击当前锁定怪物：近身按攻速出手，距离不够则朝目标寻路。
func _engage_target() -> void:
	if _target == null:
		return
	var t = entities.get_entity(_target.id)
	if t == null:
		_target = null
		return
	if t.category == "npc":
		if _is_adjacent(t):
			_talk_to_npc(t)
		elif _move_path.is_empty():
			var player = entities.get_local_player()
			if player:
				var cell := _adjacent_free_cell(player, t)
				_move_path = Pathfinder.find_path(map, Vector2i(player.grid_x, player.grid_y), cell)
		return
	_try_attack()


func _is_adjacent(e) -> bool:
	var player = entities.get_local_player()
	if player == null:
		return false
	return absi(player.grid_x - e.grid_x) + absi(player.grid_y - e.grid_y) == 1


func _talk_to_npc(e) -> void:
	if e == null:
		return
	if _talked_id == e.id:
		return
	_talked_id = e.id
	AchievementTracker.note_npc_talk()
	if e.kind == Types.Entities.RICK:
		AchievementTracker.note_location("RICKROLLD")
	var line: String = e.talk_line()
	if not line.is_empty():
		e.show_bubble(line)
		AudioManager.play_sound("npc")
	else:
		AudioManager.play_sound("npc-end")


func _unhandled_input(event: InputEvent) -> void:
	if hud.chat_focused:
		return
	if event is InputEventMouseMotion:
		_update_hovered(get_global_mouse_position())
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_click(get_global_mouse_position())
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_try_attack()


## 悬停实体：显示目标框；移开后清除非当前选中目标的高亮。地面光标跟随鼠标所在格。
func _update_hovered(pos: Vector2) -> void:
	var e = _pick_entity(pos)
	if e != _hovered:
		if _hovered != null and _hovered != _target:
			_hovered.set_selected(false)
		_hovered = e
		if _hovered != null and _hovered != _target:
			_hovered.set_selected(true)
	var pointer := "hand"
	if e != null:
		match e.category:
			"mob":
				pointer = "sword"
			"npc":
				pointer = "talk"
			"item", "chest":
				pointer = "loot"
	_set_pointer(pointer)
	var cell := Vector2i(int(floor(pos.x / TILE)), int(floor(pos.y / TILE)))
	if e == null:
		_show_hover_box(cell)
	else:
		_hide_hover_box()


func _read_direction() -> Vector2i:
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		return Vector2i(0, -1)
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		return Vector2i(0, 1)
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		return Vector2i(-1, 0)
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		return Vector2i(1, 0)
	return Vector2i.ZERO


func _try_move(dir: Vector2i) -> bool:
	var player = entities.get_local_player()
	if player == null:
		return false
	var tx: int = player.grid_x + dir.x
	var ty: int = player.grid_y + dir.y
	if map.is_colliding(tx, ty):
		return false
	var orient := _orientation_for(dir)
	player.orientation = orient
	player.apply_move(tx, ty, orient)
	GameManager.grid_x = tx
	GameManager.grid_y = ty
	NetworkManager.send_move(tx, ty)
	_after_player_moved(tx, ty)
	return true


func _orientation_for(dir: Vector2i) -> int:
	if dir == Vector2i(0, -1):
		return Types.Orientations.UP
	if dir == Vector2i(0, 1):
		return Types.Orientations.DOWN
	if dir == Vector2i(-1, 0):
		return Types.Orientations.LEFT
	return Types.Orientations.RIGHT


# ---------- 点击交互 ----------

func _on_click(pos: Vector2) -> void:
	var e = _pick_entity(pos)
	if e == null:
		_step_toward(pos)
		return
	match e.category:
		"item":
			_try_pick_item(e)
		"chest":
			_try_open_chest(e)
		"npc":
			_select_target(e)
			var player = entities.get_local_player()
			if player == null:
				return
			if _is_adjacent(e):
				_talk_to_npc(e)
			elif _move_path.is_empty():
				var cell := _adjacent_free_cell(player, e)
				_move_path = Pathfinder.find_path(map, Vector2i(player.grid_x, player.grid_y), cell)
				_show_cursor(cell)
		"mob":
			_select_target(e)
			_try_attack()
		_:
			_select_target(e)


func _pick_entity(pos: Vector2):
	var best = null
	var best_dist := PICK_RADIUS
	for e in entities.get_all().values():
		var d: float = e.global_position.distance_to(pos)
		if d < best_dist:
			best_dist = d
			best = e
	return best


func _select_target(e) -> void:
	if _target != null:
		_target.set_selected(false)
	_target = e
	_hovered = e
	_engaged_id = -1
	_talked_id = -1
	if _target != null:
		_target.set_selected(true)
	_hide_cursor()
	_hide_hover_box()


func _build_cursor() -> void:
	_cursor = Sprite2D.new()
	_cursor.centered = true
	_cursor.region_enabled = true
	_cursor_data = SpriteData.get_sprite("target")
	_cursor.texture = _cursor_data.get("texture")
	if _cursor.texture:
		_cursor.region_rect = SpriteData.get_frame_rect(_cursor_data, "move", 0)
	_cursor.visible = false
	_cursor.z_index = 50
	add_child(_cursor)


func _build_hover_box() -> void:
	_hover_box = Panel.new()
	_hover_box.size = Vector2(TILE, TILE)
	_hover_box.visible = false
	_hover_box.z_index = 40
	_hover_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_box_style = StyleBoxFlat.new()
	_hover_box_style.bg_color = Color(0, 0, 0, 0)
	_hover_box_style.set_border_width_all(2)
	_hover_box_style.set_content_margin_all(0)
	_hover_box.add_theme_stylebox_override("panel", _hover_box_style)
	add_child(_hover_box)


func _build_pointer() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_pointer = Sprite2D.new()
	_pointer.centered = false
	_pointer.z_index = 100
	layer.add_child(_pointer)
	_set_pointer("hand")
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)


func _set_pointer(name: String) -> void:
	if name == _pointer_name:
		return
	_pointer_name = name
	_pointer_data = SpriteData.get_sprite(name)
	_pointer.texture = _pointer_data.get("texture")
	_pointer.region_enabled = true
	var anims: Dictionary = _pointer_data.get("animations", {})
	var anim_name: String = "idle_down" if anims.has("idle_down") else (anims.keys()[0] if not anims.is_empty() else "")
	_pointer.region_rect = SpriteData.get_frame_rect(_pointer_data, anim_name, 0)
	var src_w: float = float(_pointer_data.get("width", 14)) * SpriteData.RENDER_SCALE
	if src_w > 0.0:
		var s: float = 14.0 / src_w
		_pointer.scale = Vector2(s, s)


func _exit_tree() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _show_hover_box(cell: Vector2i) -> void:
	if _hover_box == null:
		return
	if not map.in_bounds(cell.x, cell.y):
		_hide_hover_box()
		return
	var blocked := map.is_colliding(cell.x, cell.y)
	_hover_box_style.border_color = BLOCK_HOVER_COLOR if blocked else WALK_HOVER_COLOR
	if cell != _hover_cell or not _hover_box.visible:
		_hover_box.position = Vector2(cell.x * TILE, cell.y * TILE)
		_hover_cell = cell
	_hover_box.visible = true


func _hide_hover_box() -> void:
	if _hover_box:
		_hover_box.visible = false
	_hover_cell = Vector2i(-1, -1)


func _show_cursor(cell: Vector2i) -> void:
	if _cursor == null or _cursor.texture == null:
		return
	if not map.in_bounds(cell.x, cell.y):
		return
	if cell == _cursor_cell and _cursor.visible:
		return
	_cursor_cell = cell
	_cursor.position = Vector2(cell.x * TILE + TILE / 2.0, cell.y * TILE + TILE / 2.0)
	_cursor_frame = 0
	_cursor_timer = 0.0
	_cursor.region_rect = SpriteData.get_frame_rect(_cursor_data, "move", 0)
	_cursor.visible = true


func _hide_cursor() -> void:
	if _cursor:
		_cursor.visible = false
	_cursor_cell = Vector2i(-1, -1)


func _update_cursor(delta: float) -> void:
	if _cursor == null or not _cursor.visible:
		return
	_cursor_timer += delta
	if _cursor_timer < 0.1:
		return
	_cursor_timer -= 0.1
	var anims: Dictionary = _cursor_data.get("animations", {})
	var anim: Dictionary = anims.get("move", {})
	var length: int = int(anim.get("length", 1))
	_cursor_frame = (_cursor_frame + 1) % maxi(length, 1)
	_cursor.region_rect = SpriteData.get_frame_rect(_cursor_data, "move", _cursor_frame)


## 点击物品：相邻直接拾取；远处先寻路走过去（广播 LOOTMOVE），到达后再发 LOOT。
func _try_pick_item(e) -> void:
	var player = entities.get_local_player()
	if player == null:
		return
	var dist := maxi(absi(e.grid_x - player.grid_x), absi(e.grid_y - player.grid_y))
	if dist <= 1:
		NetworkManager.send_loot(e.id)
		entities.local_loot(e.id)
		AudioManager.play_sound("loot")
		return
	_loot_target = e
	var origin := Vector2i(player.grid_x, player.grid_y)
	_move_path = Pathfinder.find_path(map, origin, Vector2i(e.grid_x, e.grid_y))
	_show_cursor(Vector2i(e.grid_x, e.grid_y))
	NetworkManager.send_loot_move(e.grid_x, e.grid_y, e.id)


func _update_loot_target() -> void:
	if _loot_target == null:
		return
	var player = entities.get_local_player()
	if player == null:
		_loot_target = null
		return
	var item = entities.get_entity(_loot_target.id)
	if item == null:
		_loot_target = null
		return
	var arrived: bool = player.grid_x == item.grid_x and player.grid_y == item.grid_y
	if arrived or _move_path.is_empty():
		NetworkManager.send_loot(item.id)
		entities.local_loot(item.id)
		AudioManager.play_sound("loot")
		_loot_target = null
		_hide_cursor()


## 点击宝箱：相邻直接开箱；远处先寻路走过去，到达相邻格再发 OPEN。
func _try_open_chest(e) -> void:
	var player = entities.get_local_player()
	if player == null:
		return
	var dist := maxi(absi(e.grid_x - player.grid_x), absi(e.grid_y - player.grid_y))
	if dist <= 1:
		NetworkManager.send_open(e.id)
		AudioManager.play_sound("chest")
		return
	_chest_target = e
	var origin := Vector2i(player.grid_x, player.grid_y)
	_move_path = Pathfinder.find_path(map, origin, Vector2i(e.grid_x, e.grid_y))
	_show_cursor(Vector2i(e.grid_x, e.grid_y))


func _update_chest_target() -> void:
	if _chest_target == null:
		return
	var player = entities.get_local_player()
	if player == null:
		_chest_target = null
		return
	var chest = entities.get_entity(_chest_target.id)
	if chest == null:
		_chest_target = null
		return
	var dist := maxi(absi(chest.grid_x - player.grid_x), absi(chest.grid_y - player.grid_y))
	if dist <= 1 or _move_path.is_empty():
		NetworkManager.send_open(chest.id)
		AudioManager.play_sound("chest")
		_chest_target = null
		_hide_cursor()


## 周期性扫描身边主动怪：进入仇恨范围且尚未仇恨本地玩家时，上报 AGGRO。
func _check_proximity_aggro() -> void:
	var player = entities.get_local_player()
	if player == null:
		return
	for e in entities.get_all().values():
		if e.category != "mob":
			continue
		if not Types.is_aggressive_mob(e.kind):
			continue
		if e.target == -1:
			_aggro_sent.erase(e.id)
		if e.target == GameManager.player_id or _aggro_sent.has(e.id):
			continue
		var dist := maxi(absi(e.grid_x - player.grid_x), absi(e.grid_y - player.grid_y))
		if dist <= Types.aggro_range(e.kind):
			NetworkManager.send_aggro(e.id)
			_aggro_sent[e.id] = true


## 怪物挥砍扣血改由 EntityManager 收到 ATTACK 时按挥砍上报 HURT，
## 这里不再做每秒轮询，避免重复扣血。
func _check_incoming_hurt() -> void:
	pass


func _try_attack() -> void:
	if _target == null or _attack_cooldown > 0.0:
		return
	var player = entities.get_local_player()
	if player == null:
		return
	var dx: int = absi(player.grid_x - _target.grid_x)
	var dy: int = absi(player.grid_y - _target.grid_y)
	# 原版仅在正交相邻（非对角）时出手；距离不够则先走到怪物旁边的空格。
	var adjacent: bool = (dx + dy) == 1
	if adjacent:
		player.orientation = _orientation_toward(player, _target)
		if _engaged_id != _target.id:
			NetworkManager.send_attack(_target.id)
			_engaged_id = _target.id
		NetworkManager.send_hit(_target.id)
		player.play_attack()
		AudioManager.play_sound("hit1" if randf() < 0.5 else "hit2")
		_attack_cooldown = ATTACK_INTERVAL
	else:
		if _move_path.is_empty():
			var cell := _adjacent_free_cell(player, _target)
			_move_path = Pathfinder.find_path(map, Vector2i(player.grid_x, player.grid_y), cell)
			_show_cursor(cell)


func _orientation_toward(a, b) -> int:
	var dx: int = b.grid_x - a.grid_x
	var dy: int = b.grid_y - a.grid_y
	if abs(dx) >= abs(dy):
		return Types.Orientations.RIGHT if dx > 0 else Types.Orientations.LEFT
	return Types.Orientations.DOWN if dy > 0 else Types.Orientations.UP


func _step_toward(pos: Vector2) -> void:
	var player = entities.get_local_player()
	if player == null:
		return
	var target := Vector2i(int(floor(pos.x / TILE)), int(floor(pos.y / TILE)))
	var origin := Vector2i(player.grid_x, player.grid_y)
	_move_path = Pathfinder.find_path(map, origin, target)
	_show_cursor(target)


## 取怪物四周正交相邻、可站立且离玩家最近的空格；找不到则回退怪物所在格。
func _adjacent_free_cell(player, mob) -> Vector2i:
	var best := Vector2i(mob.grid_x, mob.grid_y)
	var best_dist: int = 1 << 30
	for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var c := Vector2i(mob.grid_x + d.x, mob.grid_y + d.y)
		if not map.in_bounds(c.x, c.y) or map.is_colliding(c.x, c.y):
			continue
		var dist: int = absi(c.x - player.grid_x) + absi(c.y - player.grid_y)
		if dist < best_dist:
			best_dist = dist
			best = c
	return best


# ---------- 区域：门 / 检查点 / 音乐区 ----------

func _after_player_moved(x: int, y: int) -> void:
	var dest = _check_door(x, y)
	if dest != null:
		x = int(dest.x)
		y = int(dest.y)
	_check_checkpoint(x, y)
	_check_music(x, y)
	_check_location_achievements(x, y)


func _check_door(x: int, y: int):
	var door: Dictionary = map.get_door(x, y)
	if door.is_empty():
		return null
	var player = entities.get_local_player()
	if player == null:
		return null
	var dx: int = int(door.get("x", x))
	var dy: int = int(door.get("y", y))
	var orient: int = int(door.get("orientation", Types.Orientations.DOWN))
	player.apply_teleport(dx, dy)
	player.orientation = orient
	GameManager.grid_x = dx
	GameManager.grid_y = dy
	GameManager.orientation = orient
	# 清掉旧的寻路队列与待交互目标，避免落地后继续走向旧目标。
	_move_path.clear()
	_loot_target = null
	_chest_target = null
	_target = null
	_hide_cursor()
	_hide_hover_box()
	entities.refresh_sort(player)
	_focus_camera_to_region()
	AchievementTracker.on_local_teleport()
	if bool(door.get("portal", false)):
		AudioManager.play_sound("teleport")
	NetworkManager.send_teleport(dx, dy)
	NetworkManager.send_zone()
	return door


func _check_checkpoint(x: int, y: int) -> void:
	var cp: Dictionary = map.get_checkpoint_at(x, y)
	if cp.is_empty():
		return
	var cid: int = int(cp.get("id", -1))
	if cid != _last_checkpoint_id:
		_last_checkpoint_id = cid
		NetworkManager.send_check(cid)


func _check_music(x: int, y: int) -> void:
	var mid: String = map.get_music_at(x, y)
	if mid != _last_music:
		_last_music = mid
		AudioManager.play_music(mid)
		if REGION_ACHIEVEMENT.has(mid):
			AchievementTracker.note_location(String(REGION_ACHIEVEMENT[mid]))


## 原版按坐标带判定的地点成就（墓地）。
func _check_location_achievements(x: int, y: int) -> void:
	if x <= 27 and y > 112 and y <= 123:
		AchievementTracker.note_location("TOMB_RAIDER")


func _process(delta: float) -> void:
	# 原版相机按区域块固定，不每帧跟随玩家；定位只在进场/传送后调用 _focus_camera_to_region。
	if _pointer:
		_pointer.position = get_viewport().get_mouse_position()
	_update_cursor(delta)
	_aggro_timer -= delta
	if _aggro_timer <= 0.0:
		_aggro_timer = 1.0
		_check_proximity_aggro()
		_check_incoming_hurt()
	_vis_timer -= delta
	if _vis_timer <= 0.0:
		_vis_timer = 0.25
		var view_size := get_viewport().get_visible_rect().size / camera.zoom
		entities.update_visibility(camera.global_position, view_size, 64.0)

extends Node
## 保存本地玩家与全局游戏状态（实体/方向常量统一见 script/data/Types.gd）。

# 本地玩家
var player_id: int = -1
var player_name: String = ""
var hp: int = 0
var max_hp: int = 0
var armor: int = Types.Entities.CLOTHARMOR
var weapon: int = Types.Entities.SWORD1
var grid_x: int = 0
var grid_y: int = 0
var orientation: int = Types.Orientations.DOWN

# 人口
var world_players: int = 0
var total_players: int = 0

# 实体 id -> 名称（聊天昵称解析用）
var names: Dictionary = {}

# 标志
var connected: bool = false
var entered_game: bool = false
var auto_reconnect: bool = false     # 进入游戏后允许断线自动重连

const DEFAULT_ARMOR: int = Types.Entities.CLOTHARMOR
const DEFAULT_WEAPON: int = Types.Entities.SWORD1


func _ready() -> void:
	Events.welcome.connect(_on_welcome)
	Events.health.connect(_on_health)
	Events.max_hp.connect(_on_max_hp)
	Events.population.connect(_on_population)


func _on_welcome(id: int, name: String, x: int, y: int, hit_points: int) -> void:
	apply_welcome(id, name, x, y, hit_points)


func _on_health(points: int, _is_regen: bool) -> void:
	set_health(points)


func _on_max_hp(value: int) -> void:
	set_max_hp(value)


func _on_population(world_count: int, total_count: int) -> void:
	set_population(world_count, total_count)


func reset() -> void:
	player_id = -1
	player_name = ""
	hp = 0
	max_hp = 0
	armor = DEFAULT_ARMOR
	weapon = DEFAULT_WEAPON
	grid_x = 0
	grid_y = 0
	orientation = Types.Orientations.DOWN
	world_players = 0
	total_players = 0
	names.clear()
	entered_game = false
	auto_reconnect = false


func apply_welcome(id: int, name: String, x: int, y: int, hit_points: int) -> void:
	player_id = id
	player_name = name
	grid_x = x
	grid_y = y
	hp = hit_points
	max_hp = hit_points
	entered_game = true


func set_health(points: int) -> void:
	hp = points


func set_max_hp(value: int) -> void:
	max_hp = value
	if hp > max_hp:
		hp = max_hp


func set_population(world_count: int, total_count: int) -> void:
	world_players = world_count
	total_players = total_count


func is_local_player(id: int) -> bool:
	return id == player_id


func register_name(id: int, name: String) -> void:
	if id >= 0 and not name.is_empty():
		names[id] = name


func lookup_name(id: int) -> String:
	return String(names.get(id, ""))


func unregister_name(id: int) -> void:
	names.erase(id)

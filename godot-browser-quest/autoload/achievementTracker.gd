extends Node
## 成就追踪：订阅现有事件累计计数与触发型成就，解锁后持久化并播放音效、广播 unlocked 信号。
## 计数与解锁记录均持久化到 settings.cfg；_attackers 为脱战判定的临时状态，不落盘。

signal unlocked(achievement_id: int, name: String, description: String)

const SETTINGS_PATH: String = "user://settings.cfg"

var _unlocked: Dictionary = {}   # id(int) -> true

var _rat: int = 0
var _skeleton: int = 0
var _kills: int = 0
var _damage: int = 0
var _revives: int = 0
var _attackers: Dictionary = {}   # 正在攻击本地玩家的攻击者 id -> true


func _ready() -> void:
	_load()
	Events.kill.connect(_on_kill)
	Events.damage.connect(_on_damage)
	Events.equip.connect(_on_equip)
	Events.attack.connect(_on_attack)
	Events.teleport.connect(_on_teleport)


# ---------- 事件接入 ----------

func _on_kill(kind: int) -> void:
	_kills += 1
	if kind == Types.Entities.RAT:
		_rat += 1
	elif kind == Types.Entities.SKELETON or kind == Types.Entities.SKELETON2:
		_skeleton += 1
	elif kind == Types.Entities.BOSS:
		_unlock("HERO")
	_check_thresholds()


func _on_damage(id: int, dmg: int) -> void:
	# DAMAGE 为玩家对怪物造成的伤害（inflicted），不计入承受伤害阈值。
	pass


func _on_equip(player_id: int, item_kind: int) -> void:
	if not GameManager.is_local_player(player_id):
		return
	if Types.is_weapon(item_kind):
		_unlock("A_TRUE_WARRIOR")
	elif Types.is_armor(item_kind):
		_unlock("FAT_LOOT")


func _on_attack(attacker_id: int, target_id: int) -> void:
	if GameManager.is_local_player(target_id):
		_attackers[attacker_id] = true


func _on_teleport(id: int, _x: int, _y: int) -> void:
	_clear_attackers(GameManager.is_local_player(id))


## 本地玩家踩门/传送门后调用：对齐原版脱战并判定 COWARD。
func on_local_teleport() -> void:
	_clear_attackers(true)


func _clear_attackers(is_self: bool) -> void:
	if is_self and not _attackers.is_empty():
		_unlock("COWARD")
	_attackers.clear()


# ---------- 外部钩子（位置/对话/传送门等触发点后续接入） ----------

func note_foxy() -> void:
	_unlock("FOXY")


func note_portal() -> void:
	# 原版拾取 CAKE（传送门蛋糕）解锁 FOR_SCIENCE。
	_unlock("FOR_SCIENCE")


func note_revive() -> void:
	_revives += 1
	_check_thresholds()


## 累计本地玩家承受的伤害（MEATSHIELD 阈值）。
func note_damage_taken(amount: int) -> void:
	if amount > 0:
		_damage += amount
		_check_thresholds()


func note_npc_talk() -> void:
	_unlock("SMALL_TALK")


## 位置/剧情类成就直接按成就 key 解锁（由地图/剧情判定调用）。
func note_location(key: String) -> void:
	_unlock(key)


# ---------- 判定与解锁 ----------

func _check_thresholds() -> void:
	if _rat >= 10:
		_unlock("ANGRY_RATS")
	if _skeleton >= 10:
		_unlock("SKULL_COLLECTOR")
	if _kills >= 50:
		_unlock("HUNTER")
	if _damage >= 5000:
		_unlock("MEATSHIELD")
	if _revives >= 5:
		_unlock("STILL_ALIVE")
	_save()


func _unlock(key: String) -> void:
	var def: Dictionary = Achievements.get_def(key)
	if def.is_empty():
		return
	var aid: int = int(def.get("id", -1))
	if aid < 0 or _unlocked.has(aid):
		return
	_unlocked[aid] = true
	_save()
	AudioManager.play_sound("achievement")
	unlocked.emit(aid, String(def.get("name", "")), String(def.get("desc", "")))


func is_unlocked(id: int) -> bool:
	return _unlocked.has(id)


func get_unlocked_ids() -> Array:
	return _unlocked.keys()


# ---------- 持久化 ----------

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	var arr: Array = cfg.get_value("achievements", "unlocked", [])
	for v in arr:
		_unlocked[int(v)] = true
	_rat = int(cfg.get_value("achievements", "rat", 0))
	_skeleton = int(cfg.get_value("achievements", "skeleton", 0))
	_kills = int(cfg.get_value("achievements", "kills", 0))
	_damage = int(cfg.get_value("achievements", "damage", 0))
	_revives = int(cfg.get_value("achievements", "revives", 0))


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("achievements", "unlocked", _unlocked.keys())
	cfg.set_value("achievements", "rat", _rat)
	cfg.set_value("achievements", "skeleton", _skeleton)
	cfg.set_value("achievements", "kills", _kills)
	cfg.set_value("achievements", "damage", _damage)
	cfg.set_value("achievements", "revives", _revives)
	cfg.save(SETTINGS_PATH)


## 清空本地成就与计数（删除角色时调用）。
func clear_all() -> void:
	_unlocked.clear()
	_rat = 0
	_skeleton = 0
	_kills = 0
	_damage = 0
	_revives = 0
	_attackers.clear()
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.erase_section("achievements")
	cfg.save(SETTINGS_PATH)

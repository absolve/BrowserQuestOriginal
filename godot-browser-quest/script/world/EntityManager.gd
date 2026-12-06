class_name EntityManager
extends Node2D
## 实体注册表：维护场景中全部实体，订阅 Events 同步消息并增删改实体。

const POOL_PER_CATEGORY: int = 8

var _entities: Dictionary = {}   # id(int) -> BQEntity
var _entity_layer: Node2D
var _pool: Dictionary = {}       # category(String) -> Array[BQEntity]
var map: MapManager = null       # 由 GameScene 注入，用于高原遮挡判定


func _ready() -> void:
	_entity_layer = Node2D.new()
	_entity_layer.name = "EntityLayer"
	add_child(_entity_layer)

	Events.spawn.connect(_on_spawn)
	Events.despawn.connect(_on_despawn)
	Events.entity_move.connect(_on_entity_move)
	Events.loot_move.connect(_on_loot_move)
	Events.attack.connect(_on_attack)
	Events.teleport.connect(_on_teleport)
	Events.equip.connect(_on_equip)
	Events.drop.connect(_on_drop)
	Events.destroy.connect(_on_destroy)
	Events.blink.connect(_on_blink)
	Events.entity_list.connect(_on_entity_list)
	Events.damage.connect(_on_damage)
	Events.hurt.connect(_on_hurt)
	Events.health.connect(_on_health)
	Events.max_hp.connect(_on_max_hp)
	Events.loot.connect(_on_loot)
	Events.open.connect(_on_open)
	Events.chat.connect(_on_chat)


func get_entity(id: int):
	return _entities.get(id)


func get_local_player():
	for e in _entities.values():
		if GameManager.is_local_player(e.id):
			return e
	return null


func get_all() -> Dictionary:
	return _entities


## 按相机视口裁剪：屏外实体隐藏并跳过帧动画。
func update_visibility(camera_pos: Vector2, view_size: Vector2, margin: float) -> void:
	var half := view_size * 0.5 + Vector2(margin, margin)
	var rect := Rect2(camera_pos - half, half * 2.0)
	for e in _entities.values():
		e.update_view(rect.has_point(e.global_position))


func clear_all() -> void:
	for e in _entities.values():
		e.queue_free()
	_entities.clear()
	for cat in _pool.keys():
		for e in _pool[cat]:
			e.queue_free()
	_pool.clear()


# ---------- 事件处理 ----------

func spawn_local_player(payload: Dictionary) -> void:
	_create_entity(payload)


func _on_spawn(payload: Dictionary) -> void:
	_create_entity(payload)


func _create_entity(payload: Dictionary) -> void:
	var id: int = int(payload.get("id", -1))
	if id == -1 or _entities.has(id):
		return
	var category: String = String(payload.get("category", ""))
	var entity := _obtain(category)
	if entity.get_parent() == null:
		_entity_layer.add_child(entity)
	entity.setup(payload)
	_entities[id] = entity
	GameManager.register_name(id, entity.entity_name)
	_apply_sort(entity)


func _apply_sort(entity: BQEntity) -> void:
	var plateau: bool = map != null and map.is_plateau(entity.grid_x, entity.grid_y)
	entity.apply_sort(plateau)


## 传送/换区后按新格子重算高原层级与遮挡排序。
func refresh_sort(entity: BQEntity) -> void:
	if entity != null:
		_apply_sort(entity)


func _on_chat(player_id: int, text: String) -> void:
	var e = get_entity(player_id)
	if e:
		e.show_bubble(text)


func _obtain(category: String) -> BQEntity:
	var arr: Array = _pool.get(category, [])
	while not arr.is_empty():
		var candidate = arr.pop_back()
		if is_instance_valid(candidate):
			return candidate
	return BQEntity.new()


func _recycle(entity: BQEntity) -> void:
	var category: String = entity.category
	entity.prepare_for_recycle()
	var arr: Array = _pool.get(category, [])
	if arr.size() >= POOL_PER_CATEGORY:
		entity.queue_free()
		return
	if not _pool.has(category):
		_pool[category] = arr
	arr.append(entity)
	_entity_layer.remove_child(entity)


func _on_despawn(id: int) -> void:
	# 宝箱在 DESPAWN 时本地播开箱死亡动画，延迟回收；其余实体即时移除。
	if _entities.has(id) and _entities[id].category == "chest":
		var e = _entities[id]
		_entities.erase(id)
		GameManager.unregister_name(id)
		e.play_open_chest()
		var t := get_tree().create_timer(0.6)
		t.timeout.connect(_recycle.bind(e))
	else:
		_remove_entity(id)


func _on_destroy(id: int) -> void:
	_remove_entity(id)


func _remove_entity(id: int) -> void:
	if _entities.has(id):
		for e in _entities.values():
			if e.target == id:
				e.target = -1
		var e = _entities[id]
		_entities.erase(id)
		GameManager.unregister_name(id)
		_recycle(e)


func _on_entity_move(id: int, x: int, y: int) -> void:
	var e = get_entity(id)
	if e:
		e.apply_move(x, y)
		_apply_sort(e)


func _on_loot_move(id: int, item_id: int) -> void:
	var player = get_entity(id)
	var item = get_entity(item_id)
	if player and item:
		player.apply_move(item.grid_x, item.grid_y)
		_apply_sort(player)


func _on_loot(item_id: int) -> void:
	_apply_loot(item_id)


## 本地拾取乐观更新：服务端广播默认排除自己，物品移除与换装外观需客户端本地落地。
func local_loot(item_id: int) -> void:
	_apply_loot(item_id)


func _apply_loot(item_id: int) -> void:
	var e = get_entity(item_id)
	if e:
		if e.kind == Types.Entities.FIREPOTION:
			var player = get_entity(GameManager.player_id)
			if player:
				player.start_invincible()
				AudioManager.play_sound("firefox")
			AchievementTracker.note_foxy()
		elif e.kind == Types.Entities.CAKE:
			AchievementTracker.note_portal()
		if Types.is_armor(e.kind) or Types.is_weapon(e.kind):
			var player = get_entity(GameManager.player_id)
			if player:
				if Types.is_armor(e.kind):
					GameManager.armor = e.kind
				else:
					GameManager.weapon = e.kind
				player.set_equipment(GameManager.player_id, e.kind)
				Events.equip.emit(GameManager.player_id, e.kind)
		var loot_msg: String = String(Types.LOOT_MESSAGES.get(e.kind, ""))
		if not loot_msg.is_empty():
			Events.notify.emit(loot_msg)
		if e.was_dropped and not e.involved.has(GameManager.player_id):
			AchievementTracker.note_location("NINJA_LOOT")
	_remove_entity(item_id)


func _on_open(chest_id: int) -> void:
	var e = get_entity(chest_id)
	if e:
		e.play_open_chest()


func _on_attack(attacker_id: int, target_id: int) -> void:
	var attacker = get_entity(attacker_id)
	if attacker:
		attacker.target = target_id
		var target = get_entity(target_id)
		if target:
			attacker.orientation = _orientation_toward(attacker, target)
		attacker.play_attack()
	if target == null:
		target = get_entity(target_id)
	if target:
		target.play_sparks()
		target.flash_marker()
	# 怪物挥砍到本地玩家：上报 HURT，服务端据此扣血（对齐原版攻击 tick）。
	if attacker != null and attacker.category == "mob" and target_id == GameManager.player_id:
		var victim = target if target != null else get_entity(GameManager.player_id)
		if victim != null and not victim.is_invincible():
			NetworkManager.send_hurt(attacker_id)


func _orientation_toward(a, b) -> int:
	var dx: int = b.grid_x - a.grid_x
	var dy: int = b.grid_y - a.grid_y
	if absi(dx) >= absi(dy):
		return Types.Orientations.RIGHT if dx > 0 else Types.Orientations.LEFT
	return Types.Orientations.DOWN if dy > 0 else Types.Orientations.UP


func _on_teleport(id: int, x: int, y: int) -> void:
	var e = get_entity(id)
	if e:
		e.apply_teleport(x, y)
		_apply_sort(e)


func _on_equip(player_id: int, item_kind: int) -> void:
	for e in _entities.values():
		e.set_equipment(player_id, item_kind)
	if GameManager.is_local_player(player_id):
		if Types.is_armor(item_kind):
			GameManager.armor = item_kind
		elif Types.is_weapon(item_kind):
			GameManager.weapon = item_kind


func _on_drop(mob_id: int, item_id: int, item_kind: int, involved: Array) -> void:
	var mob = get_entity(mob_id)
	var x: int = mob.grid_x if mob else 0
	var y: int = mob.grid_y if mob else 0
	_on_spawn({
		"id": item_id, "kind": item_kind, "x": x, "y": y,
		"category": "item", "was_dropped": true, "involved": involved,
	})


func _on_blink(item_id: int) -> void:
	var e = get_entity(item_id)
	if e:
		e.set_blink_visible(not e._blink_visible)


func _on_damage(id: int, dmg: int) -> void:
	var e = get_entity(id)
	if e:
		e.apply_damage(dmg)


func _on_hurt(id: int) -> void:
	var e = get_entity(id)
	if e:
		e.flash_hurt()
		e.play_sparks()


func _on_health(points: int, is_regen: bool) -> void:
	var e = get_entity(GameManager.player_id)
	if e == null:
		return
	var old: int = e.hp
	e.set_hp(points)
	if points < old:
		var dmg: int = old - points
		e.hurt_flash()
		AudioManager.play_sound("hurt")
		e.spawn_float_text("-" + str(dmg), Color(1.0, 0.32, 0.28))
		AchievementTracker.note_damage_taken(dmg)
	elif points > old and not is_regen:
		e.spawn_float_text("+" + str(points - old), Color(0.45, 1.0, 0.45))


func _on_max_hp(value: int) -> void:
	var e = get_entity(GameManager.player_id)
	if e:
		e.set_hp(e.hp, value)


func _on_entity_list(ids: Array) -> void:
	# reconcile：列表外的实体移除（服务端推送的可见实体集合）
	var keep := {}
	var unknown: Array = []
	for raw in ids:
		var id := int(raw)
		keep[id] = true
		if not _entities.has(id) and id != GameManager.player_id:
			unknown.append(id)
	for id in _entities.keys():
		if not keep.has(id) and not GameManager.is_local_player(id):
			_remove_entity(id)

	# 向服务端请求未知实体的生成信息（对齐原版 sendWho(newIds)）
	if unknown.size() > 0:
		NetworkManager.send_who(unknown)

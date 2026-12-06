class_name BQEntity
extends Node2D
## 实体基类：玩家 / 怪物 / NPC / 物品 / 宝箱的公共表现与状态。
## 负责精灵帧动画、朝向翻转、位置插值、头顶名称标签。

const TILE: int = 48

var id: int = -1
var kind: int = 0
var category: String = ""
var grid_x: int = 0
var grid_y: int = 0
var orientation: int = Types.Orientations.DOWN
var entity_name: String = ""
var armor: int = 0
var weapon: int = 0
var target: int = -1
var was_dropped: bool = false
var involved: Array = []

var state: String = "idle"

var hp: int = 1
var max_hp: int = 1
var is_dead: bool = false

const INVINCIBLE_DURATION: float = 15.0
var _invincible: bool = false
var _invincible_timer: float = 0.0

const BAR_W: int = 24

var _body: Sprite2D
var _weapon_sprite: Sprite2D
var _marker: Sprite2D
var _shadow: Sprite2D
var _name_label: Label
var _bar_bg: ColorRect
var _bar_fill: ColorRect
var _bubble: PanelContainer
var _bubble_label: Label
var _bubble_tail: Polygon2D
var _bubble_timer: float = 0.0
var _talk_index: int = 0
var _sprite_data: Dictionary = {}
var _weapon_data: Dictionary = {}
var _anim_key: String = ""
var _frame: int = 0
var _frame_timer: float = 0.0
var _walk_timer: float = 0.0
var _dead: bool = false
var _selected: bool = false
var _attacked_timer: float = 0.0
var _in_view: bool = true
var _blink_visible: bool = true
var _hurt_tween: Tween
var _atk_timer: float = 0.0
var _move_tween: Tween

# 速度（毫秒），角色基值对齐 character.js；怪物按 Types.MOB_SPEEDS 覆盖。
var _spd_atk: int = 50
var _spd_walk: int = 100
var _spd_idle: int = 450
var _spd_move: int = 120


## 回收进对象池前：清理状态、补间与全部子节点，引用置空待 setup 重建。
func prepare_for_recycle() -> void:
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	id = -1
	kind = 0
	category = ""
	grid_x = 0
	grid_y = 0
	orientation = Types.Orientations.DOWN
	entity_name = ""
	armor = 0
	weapon = 0
	target = -1
	was_dropped = false
	involved = []
	state = "idle"
	hp = 1
	max_hp = 1
	is_dead = false
	_dead = false
	_invincible = false
	_invincible_timer = 0.0
	_selected = false
	_attacked_timer = 0.0
	_sprite_data = {}
	_weapon_data = {}
	_anim_key = ""
	_frame = 0
	_frame_timer = 0.0
	_walk_timer = 0.0
	_atk_timer = 0.0
	_spd_atk = 50
	_spd_walk = 100
	_spd_idle = 450
	_spd_move = 120
	_in_view = true
	_blink_visible = true
	_bubble_timer = 0.0
	_talk_index = 0
	modulate = Color.WHITE
	scale = Vector2.ONE
	visible = false
	for c in get_children():
		c.queue_free()
	_body = null
	_weapon_sprite = null
	_marker = null
	_shadow = null
	_name_label = null
	_bar_bg = null
	_bar_fill = null
	_bubble = null
	_bubble_label = null
	_bubble_tail = null


func setup(payload: Dictionary) -> void:
	if get_child_count() > 0:
		for c in get_children().duplicate():
			remove_child(c)
			c.free()
	id = int(payload.get("id", -1))
	kind = int(payload.get("kind", 0))
	category = String(payload.get("category", ""))
	grid_x = int(payload.get("x", 0))
	grid_y = int(payload.get("y", 0))
	orientation = int(payload.get("orientation", Types.Orientations.DOWN))
	entity_name = String(payload.get("name", ""))
	armor = int(payload.get("armor", 0))
	weapon = int(payload.get("weapon", 0))
	target = int(payload.get("target", -1))
	was_dropped = bool(payload.get("was_dropped", false))
	involved = payload.get("involved", [])

	if category == "player":
		max_hp = GameManager.max_hp if GameManager.max_hp > 0 else 1
		hp = GameManager.hp if GameManager.hp > 0 else max_hp
	elif category == "mob" or category == "npc":
		max_hp = 100
		hp = max_hp

	_resolve_speeds()
	_build_visual()
	position = _cell_position()
	_refresh_body_sprite()
	if category == "player":
		_refresh_weapon_sprite()
	_refresh_label()
	_refresh_bar()
	_shadow.visible = category == "player" or category == "mob" or category == "npc" or category == "item"
	_play_state("idle")


func _build_visual() -> void:
	_shadow = Sprite2D.new()
	_shadow.centered = true
	_shadow.region_enabled = true
	var shadow_data: Dictionary = SpriteData.get_sprite("shadow16")
	_shadow.texture = shadow_data.get("texture")
	if _shadow.texture:
		_shadow.region_rect = SpriteData.get_frame_rect(shadow_data, "idle", 0)
	_shadow.position = Vector2(0, 8)
	_shadow.z_index = -1
	_shadow.modulate = Color(0, 0, 0, 0.35)
	add_child(_shadow)

	_body = Sprite2D.new()
	_body.centered = true
	_body.region_enabled = true
	add_child(_body)

	_weapon_sprite = Sprite2D.new()
	_weapon_sprite.centered = true
	_weapon_sprite.region_enabled = true
	add_child(_weapon_sprite)

	_marker = Sprite2D.new()
	_marker.centered = true
	_marker.region_enabled = true
	var marker_data: Dictionary = SpriteData.get_sprite("target")
	_marker.texture = marker_data.get("texture")
	if _marker.texture:
		_marker.region_rect = SpriteData.get_frame_rect(marker_data, "move", 0)
	_marker.position = Vector2(0, 8)
	_marker.visible = false
	add_child(_marker)

	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 10)
	_name_label.position = Vector2(-40, -28)
	_name_label.z_index = 10
	add_child(_name_label)

	_bar_bg = ColorRect.new()
	_bar_bg.position = Vector2(-BAR_W / 2.0, -20)
	_bar_bg.size = Vector2(BAR_W, 4)
	_bar_bg.color = Color(0, 0, 0, 0.6)
	_bar_bg.z_index = 10
	add_child(_bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.position = Vector2(1, 1)
	_bar_fill.size = Vector2(BAR_W - 2, 2)
	_bar_fill.color = Color(0.35, 0.85, 0.3)
	_bar_bg.add_child(_bar_fill)


func _cell_position() -> Vector2:
	return Vector2(grid_x * TILE + TILE / 2.0, grid_y * TILE + TILE / 2.0)


## 按精灵 JSON 的 offset_x/offset_y（×RENDER_SCALE）换算到以格子中心为原点的精灵中心位置。
func _anchor_offset(data: Dictionary) -> Vector2:
	var scale := SpriteData.RENDER_SCALE
	var ox := int(data.get("offset_x", -16)) * scale
	var oy := int(data.get("offset_y", -16)) * scale
	var fw := int(data.get("width", 16)) * scale
	var fh := int(data.get("height", 16)) * scale
	return Vector2(ox - TILE / 2.0 + fw / 2.0, oy - TILE / 2.0 + fh / 2.0)


# ---------- 精灵解析 ----------

func _resolve_speeds() -> void:
	_spd_atk = _resolve_speed("atk", 50)
	_spd_walk = _resolve_speed("walk", 100)
	_spd_idle = _resolve_speed("idle", 450)
	_spd_move = _resolve_speed("move", 120)


func _resolve_speed(key: String, default_ms: int) -> int:
	if category == "mob":
		var v := Types.get_mob_speed_ms(kind, key)
		if v > 0:
			return v
	elif category == "npc":
		var nv := Types.get_npc_speed_ms(kind, key)
		if nv > 0:
			return nv
	return default_ms


func _resolve_body_id() -> String:
	match category:
		"item":
			return "item-" + Types.get_kind_name(kind)
		"chest":
			return "chest"
		"player":
			if _invincible:
				return "firefox"
			return Types.get_kind_name(armor) if armor != 0 else "clotharmor"
		_:
			return Types.get_kind_name(kind)


func _resolve_weapon_id() -> String:
	return Types.get_kind_name(weapon) if weapon != 0 else ""


func _refresh_body_sprite() -> void:
	var sprite_id := _resolve_body_id()
	if sprite_id.is_empty():
		return
	_sprite_data = SpriteData.get_sprite(sprite_id)
	_body.texture = _sprite_data.get("texture")
	_body.position = _anchor_offset(_sprite_data)
	_frame = 0
	_frame_timer = 0.0
	_play_state(state)


func _refresh_weapon_sprite() -> void:
	var weapon_id := _resolve_weapon_id()
	if weapon_id.is_empty():
		_weapon_sprite.texture = null
		_weapon_data = {}
		return
	_weapon_data = SpriteData.get_sprite(weapon_id)
	_weapon_sprite.texture = _weapon_data.get("texture")
	_weapon_sprite.position = _anchor_offset(_weapon_data)


func _refresh_label() -> void:
	if category == "player" or category == "npc":
		_name_label.text = entity_name
		_name_label.visible = not entity_name.is_empty()
	else:
		_name_label.visible = false


# ---------- 状态与动画 ----------

func apply_move(x: int, y: int, orient: int = -1) -> void:
	grid_x = x
	grid_y = y
	if orient != -1:
		orientation = orient
	var move_dur := _spd_move / 1000.0
	var target_pos := _cell_position()
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	if position.distance_to(target_pos) > TILE * 1.5:
		position = target_pos
	else:
		_move_tween = create_tween()
		_move_tween.tween_property(self, "position", target_pos, move_dur)
	_walk_timer = move_dur
	_play_state("walk")


func apply_teleport(x: int, y: int) -> void:
	if _move_tween and _move_tween.is_valid():
		_move_tween.kill()
	grid_x = x
	grid_y = y
	position = _cell_position()


func set_equipment(player_id: int, item_kind: int) -> void:
	if player_id != id:
		return
	if Types.is_armor(item_kind):
		armor = item_kind
		_refresh_body_sprite()
	elif Types.is_weapon(item_kind):
		weapon = item_kind
		_refresh_weapon_sprite()


func set_selected(on: bool) -> void:
	_selected = on
	if _marker:
		_marker.visible = on
	_restore_modulate()


## 受击者短暂头顶目标标记（已被选中则不覆盖）。
func flash_marker() -> void:
	if _selected:
		return
	_attacked_timer = 0.6
	if _marker:
		_marker.visible = true


## 视野裁剪：由实体管理器按相机视口写入是否在屏内。
func update_view(in_view: bool) -> void:
	_in_view = in_view
	visible = _in_view and _blink_visible


## 物品闪烁（BLINK 消息）：与视野裁剪分离，互不覆盖。
func set_blink_visible(on: bool) -> void:
	_blink_visible = on
	visible = _in_view and _blink_visible


func play_attack() -> void:
	_atk_timer = 0.0
	_play_state("atk")


func is_invincible() -> bool:
	return _invincible


const BUBBLE_LIFETIME: float = 5.0

## 头顶聊天气泡：5 秒生命周期，重复触发重置计时并更新文本。
func show_bubble(raw_text: String) -> void:
	if not _is_character():
		return
	var text := _strip_tags(raw_text).strip_edges()
	if text.is_empty():
		return
	if _bubble == null:
		_bubble = PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(45.0 / 255.0, 45.0 / 255.0, 45.0 / 255.0, 0.8)
		style.set_corner_radius_all(8)
		style.set_content_margin_all(6)
		_bubble.add_theme_stylebox_override("panel", style)
		_bubble.modulate = Color.WHITE
		_bubble_label = Label.new()
		_bubble_label.add_theme_font_size_override("font_size", 9)
		_bubble_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
		_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bubble_label.custom_minimum_size = Vector2(90, 0)
		_bubble.add_child(_bubble_label)
		_bubble.z_index = 15
		add_child(_bubble)
		_bubble_tail = Polygon2D.new()
		_bubble_tail.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(0, 8)])
		_bubble_tail.color = Color(45.0 / 255.0, 45.0 / 255.0, 45.0 / 255.0, 0.8)
		_bubble_tail.z_index = 14
		add_child(_bubble_tail)
	_bubble_label.text = text
	_bubble.visible = true
	if _bubble_tail:
		_bubble_tail.visible = true
	_bubble.reset_size()
	var bubble_w := _bubble.size.x
	_bubble.position = Vector2(-bubble_w / 2.0, -46)
	if _bubble_tail:
		_bubble_tail.position = Vector2(0, -46 + _bubble.size.y)
	_bubble_timer = BUBBLE_LIFETIME


## 取下一条 NPC 台词（按 kind 循环），无台词返回空串。
func talk_line() -> String:
	var kind_name := Types.get_kind_name(kind)
	var lines: Array = NpcDialogue.lines_for(kind_name)
	if lines.is_empty():
		return ""
	var msg: String = String(lines[_talk_index % lines.size()])
	_talk_index += 1
	return msg


## 按格子 Y 做深度排序：屏幕下方（大 y）后画压前；高原格层级偏移。
func apply_sort(on_plateau: bool) -> void:
	z_index = grid_y * 2 + (1 if on_plateau else 0)


func _strip_tags(s: String) -> String:
	var out := ""
	var in_tag := false
	for ch in s:
		if ch == "<":
			in_tag = true
		elif ch == ">":
			in_tag = false
			continue
		if not in_tag:
			out += ch
	return out


## 进入无敌状态（火焰药水）：外观切 firefox，持续 INVINCIBLE_DURATION 秒后恢复。
func start_invincible() -> void:
	if category != "player":
		return
	_invincible = true
	_invincible_timer = INVINCIBLE_DURATION
	_refresh_body_sprite()


func stop_invincible() -> void:
	_invincible = false
	_invincible_timer = 0.0
	_refresh_body_sprite()


## 开箱：切到通用死亡精灵播死亡动画，隐藏脚下阴影（对齐原版 chest.onOpen）。
func play_open_chest() -> void:
	if category != "chest":
		return
	if _shadow:
		_shadow.visible = false
	_sprite_data = SpriteData.get_sprite("death")
	_body.texture = _sprite_data.get("texture")
	_play_state("death")
	var tween := create_tween()
	modulate = Color(1.4, 1.4, 1.4)
	tween.tween_property(self, "scale", Vector2(1.15, 1.15), 0.08)
	tween.tween_property(self, "scale", Vector2.ONE, 0.12)


func play_hurt() -> void:
	flash_hurt()
	_play_state("idle")


## 在目标身上播放一段命中火花特效，播完自动回池复用。
func play_sparks() -> void:
	if is_dead:
		return
	var fx := EffectSprite.obtain("sparks", "idle", 0.05)
	add_child(fx)


func die() -> void:
	if is_dead:
		return
	is_dead = true
	_dead = true
	_bar_bg.visible = false
	if _weapon_sprite:
		_weapon_sprite.visible = false
	# 除老鼠外的怪物切换到通用死亡精灵表
	if category == "mob" and kind != Types.Entities.RAT:
		_sprite_data = SpriteData.get_sprite("death")
		_body.texture = _sprite_data.get("texture")
	_play_state("death")
	if GameManager.is_local_player(id):
		Events.player_dead.emit(id)


# ---------- 血量与受击 ----------

func _is_character() -> bool:
	return category == "player" or category == "mob" or category == "npc"


func set_hp(value: int, max_value: int = -1) -> void:
	if max_value >= 0:
		max_hp = max_value
	hp = clampi(value, 0, max_hp)
	_refresh_bar()
	if hp <= 0:
		die()


func apply_damage(dmg: int) -> void:
	if is_dead:
		return
	hp = maxi(0, hp - dmg)
	_refresh_bar()
	flash_hurt()
	if dmg > 0:
		spawn_float_text("-" + str(dmg), Color(1.0, 0.32, 0.28))
	if hp <= 0:
		die()


func heal(points: int) -> void:
	if is_dead:
		return
	hp = mini(max_hp, hp + points)
	_refresh_bar()
	if points > 0:
		spawn_float_text("+" + str(points), Color(0.45, 1.0, 0.45))


## 在实体头顶生成一段上浮淡出的飘字（伤害/治疗）。
func spawn_float_text(text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 10)
	label.position = Vector2(-10, -28)
	label.z_index = 20
	label.modulate = color
	add_child(label)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 14.0, 0.7)
	tween.tween_property(label, "modulate:a", 0.0, 0.7)
	tween.tween_callback(label.queue_free).set_delay(0.7)


func flash_hurt() -> void:
	if is_dead:
		return
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	modulate = Color(1.0, 0.35, 0.35)
	_hurt_tween = create_tween()
	_hurt_tween.tween_callback(_restore_modulate).set_delay(0.1)


## 本地玩家受击白闪（对齐原版 hurtSprite 75ms 高亮闪帧）。
func hurt_flash() -> void:
	if is_dead:
		return
	if _hurt_tween and _hurt_tween.is_valid():
		_hurt_tween.kill()
	modulate = Color(2.0, 2.0, 2.0)
	_hurt_tween = create_tween()
	_hurt_tween.tween_callback(_restore_modulate).set_delay(0.075)


func _restore_modulate() -> void:
	modulate = Color(1.0, 1.0, 0.55) if _selected else Color.WHITE


func _refresh_bar() -> void:
	if _bar_bg == null:
		return
	var show := _is_character() and not GameManager.is_local_player(id) and max_hp > 0 and not is_dead
	_bar_bg.visible = show
	if not show:
		return
	var ratio: float = clampf(float(hp) / float(max_hp), 0.0, 1.0)
	_bar_fill.size.x = (BAR_W - 2) * ratio
	if ratio > 0.5:
		_bar_fill.color = Color(0.35, 0.85, 0.3)
	elif ratio > 0.25:
		_bar_fill.color = Color(0.9, 0.8, 0.25)
	else:
		_bar_fill.color = Color(0.85, 0.3, 0.25)


func _play_state(new_state: String) -> void:
	state = new_state
	var suffix := _anim_suffix()
	var candidates: Array[String]
	match new_state:
		"death":
			candidates = ["death"]
		"atk":
			candidates = ["atk_" + suffix, "idle_" + suffix]
		"walk":
			candidates = ["walk_" + suffix, "idle_" + suffix]
		_:
			candidates = ["idle_" + suffix, "idle_down"]

	for key in candidates:
		if SpriteData.has_animation(_sprite_data, key):
			if _anim_key == key:
				return # 同名动画重复触发不重置帧，对齐原版 setAnimation
			_anim_key = key
			_frame = 0
			_frame_timer = 0.0
			return
	_anim_key = ""


func _anim_suffix() -> String:
	match orientation:
		Types.Orientations.LEFT: return "right"
		Types.Orientations.RIGHT: return "right"
		Types.Orientations.UP: return "up"
		Types.Orientations.DOWN: return "down"
	return "down"


func _state_duration() -> float:
	match state:
		"atk": return _spd_atk / 1000.0
		"walk": return _spd_walk / 1000.0
		"death": return 0.12
		_: return _spd_idle / 1000.0


func _process(delta: float) -> void:
	if not visible:
		return
	if _invincible:
		_invincible_timer -= delta
		if _invincible_timer <= 0.0:
			stop_invincible()
	if _attacked_timer > 0.0:
		_attacked_timer -= delta
		if _attacked_timer <= 0.0 and _marker and not _selected:
			_marker.visible = false
	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0 and _bubble:
			_bubble.visible = false
			if _bubble_tail:
				_bubble_tail.visible = false
	if _sprite_data.is_empty() or _body.texture == null:
		return
	_frame_timer += delta
	var dur := _state_duration()
	if _frame_timer >= dur:
		_frame_timer -= dur
		_advance_frame()
	if state == "atk":
		_atk_timer += delta
		if _atk_timer >= 0.25:
			_play_state("idle")
	if state == "walk":
		_walk_timer -= delta
		if _walk_timer <= 0.0:
			_play_state("idle")
	_update_frame_rect()


func _advance_frame() -> void:
	var anims: Dictionary = _sprite_data.get("animations", {})
	var anim: Dictionary = anims.get(_anim_key, {})
	var length: int = int(anim.get("length", 1))
	if length <= 1:
		return
	if state == "death" and _frame >= length - 1:
		return # 死亡动画停在最后一帧
	_frame = (_frame + 1) % length


func _update_frame_rect() -> void:
	if _anim_key.is_empty():
		return
	var rect := SpriteData.get_frame_rect(_sprite_data, _anim_key, _frame)
	_body.region_rect = rect
	_body.flip_h = orientation == Types.Orientations.LEFT
	if _weapon_sprite.texture and not _weapon_data.is_empty():
		var wkey := _anim_key
		if not SpriteData.has_animation(_weapon_data, wkey):
			wkey = "idle_down"
		_weapon_sprite.region_rect = SpriteData.get_frame_rect(_weapon_data, wkey, _frame)
		_weapon_sprite.flip_h = _body.flip_h

class_name HUD
extends Control
## 游戏内 HUD：底部操作栏（血条/护甲槽/武器槽/通知/人数/按钮）、聊天、
## 成就面板、断线与阵亡遮罩。

var chat_focused: bool = false

# ---------- 底部栏 ----------
var _bar_bg: ColorRect
var _hp_frame: TextureRect
var _hp_fill: ColorRect
var _hp_label: Label
var _armor_slot: PanelContainer
var _armor_icon: Sprite2D
var _weapon_slot: PanelContainer
var _weapon_icon: Sprite2D
var _notify_old: Label
var _notify_new: Label
var _pop_label: Label
var _btn_chat: TextureButton
var _btn_ach: TextureButton
var _btn_help: TextureButton
var _btn_mute: TextureButton
var _help_panel: PanelContainer
var _credits_panel: PanelContainer
var _about_panel: PanelContainer
var _settings_panel: PanelContainer
var _settings_enabled: CheckBox
var _settings_volume: HSlider
var _settings_url: LineEdit
var _settings_url_status: Label

# ---------- 聊天 ----------
var _chat_history: RichTextLabel
var _chat_input: LineEdit

# ---------- 成就 ----------
var _ach_panel: PanelContainer
var _ach_list: RichTextLabel
var _ach_open: bool = false
var _ach_label: Label
var _ach_tween: Tween

# ---------- 遮罩 ----------
var _overlay: ColorRect
var _overlay_label: Label
var _overlay_button: Button
var _death_overlay: ColorRect
var _death_button: Button

# ---------- 通知条 / tooltip / 弹窗 ----------
var _notify_tween: Tween
var _tooltip: PanelContainer
var _tooltip_label: RichTextLabel
var _pop_panel: PanelContainer
var _pop_text: Label
var _ach_page: int = 0
var _ach_prev: Button
var _ach_next: Button
var _ach_count: Label
const ACH_PAGE_SIZE: int = 4

const BAR_H: int = 51
const BARSHEET: String = "res://sprite/barsheet.png"

# barsheet(img/3, 1440×240) 切片区域（按原版 CSS img/1 坐标 ×1.5 核对）
const R_HPFRAME: Rect2 = Rect2(0, 51, 306, 39)
const R_CHAT: Rect2 = Rect2(306, 51, 42, 45)
const R_ACH: Rect2 = Rect2(432, 51, 42, 45)
const R_HELP: Rect2 = Rect2(558, 51, 42, 45)
const R_MUTE_ON: Rect2 = Rect2(684, 51, 42, 45)
const R_MUTE_OFF: Rect2 = Rect2(768, 51, 42, 45)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_bottom_bar()
	_build_chat()
	_build_tooltip()
	_build_achievements()
	_build_population_popup()
	_build_help_panel()
	_build_info_panels()
	_build_settings_panel()
	_build_overlay()
	_build_death_overlay()
	_build_achievement_toast()
	_relayout()
	resized.connect(_relayout)

	Events.health.connect(_on_health)
	Events.max_hp.connect(_on_max_hp)
	Events.population.connect(_on_population)
	Events.chat.connect(_on_chat)
	Events.equip.connect(_on_equipment_changed)
	Events.disconnected.connect(_on_connection_lost)
	Events.timeout.connect(_on_connection_lost)
	Events.reconnect_retry.connect(_on_reconnect_retry)
	Events.reconnect_failed.connect(_on_reconnect_failed)
	Events.connected.connect(_on_connected)
	AchievementTracker.unlocked.connect(_on_achievement_unlocked)
	AchievementTracker.unlocked.connect(_refresh_achievement_list)
	Events.player_dead.connect(_on_player_dead)
	Events.welcome.connect(_hide_death_overlay)
	Events.notify.connect(show_notification)
	Events.kill.connect(_on_kill_notify)

	_refresh_hp()
	_refresh_equipment()
	_refresh_population()
	_refresh_achievement_list()


func _relayout() -> void:
	var vw := size.x
	var vh := size.y
	if vw < 10 or vh < 10:
		vw = get_viewport().get_visible_rect().size.x
		vh = get_viewport().get_visible_rect().size.y
	if vw < 10 or vh < 10:
		vw = 1920.0
		vh = 1080.0
	var bar_y := vh - BAR_H

	# 底栏背景
	_bar_bg.position = Vector2(0, bar_y)
	_bar_bg.size = Vector2(vw, BAR_H)

	# 左侧：血条
	_hp_frame.position = Vector2(14, bar_y + 6)
	_hp_frame.size = Vector2(210, 39)
	_hp_fill.position = Vector2(47, bar_y + 11)
	_hp_fill.size = Vector2(160, 26)
	_hp_label.position = Vector2(196, bar_y + 14)

	# 装备槽
	_armor_slot.position = Vector2(238, bar_y + 7)
	_weapon_slot.position = Vector2(284, bar_y + 7)
	_armor_icon.position = Vector2(20, 20)
	_weapon_icon.position = Vector2(20, 20)

	# 中央通知（双行轮换：新消息上行，上一条下沉）
	_notify_new.position = Vector2(vw / 2.0 - 120, bar_y + 4)
	_notify_new.size = Vector2(240, 22)
	_notify_old.position = Vector2(vw / 2.0 - 120, bar_y + 26)
	_notify_old.size = Vector2(240, 22)

	# 右侧人数
	_pop_label.position = Vector2(vw - 380, bar_y + 17)
	_pop_label.size = Vector2(200, 26)

	# 右侧按钮
	var btn_y := bar_y + 10
	var gap := 40
	var bx := vw - 16
	for btn in [_btn_mute, _btn_help, _btn_ach, _btn_chat]:
		bx -= 34
		btn.position = Vector2(bx, btn_y)
		btn.size = Vector2(34, 34)
		bx -= gap

	# 聊天
	_chat_history.position = Vector2(12, bar_y - 118)
	_chat_history.size = Vector2(368, 84)
	_chat_input.position = Vector2(12, bar_y - 30)
	_chat_input.size = Vector2(368, 24)

	# 帮助 / Credits / About 面板居中
	_help_panel.position = Vector2(vw / 2.0 - 210, vh / 2.0 - 110)
	_credits_panel.position = Vector2(vw / 2.0 - 230, vh / 2.0 - 125)
	_about_panel.position = Vector2(vw / 2.0 - 230, vh / 2.0 - 125)
	if _settings_panel:
		_settings_panel.position = Vector2(vw / 2.0 - 230, vh / 2.0 - 130)


# ---------- 底部操作栏 ----------

func _region(rect: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = load(BARSHEET)
	atlas.region = rect
	return atlas


func _build_bottom_bar() -> void:
	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(0.10, 0.10, 0.10, 0.92)
	add_child(_bar_bg)

	# 血条（背景框自带红心）
	_hp_frame = TextureRect.new()
	_hp_frame.texture = _region(R_HPFRAME)
	_hp_frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	add_child(_hp_frame)

	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.35, 0.85, 0.3)
	add_child(_hp_fill)

	_hp_label = Label.new()
	_hp_label.text = "0/0"
	add_child(_hp_label)

	# 装备槽
	_armor_slot = _make_slot()
	add_child(_armor_slot)
	_armor_icon = Sprite2D.new()
	_armor_icon.centered = true
	_armor_slot.add_child(_armor_icon)

	_weapon_slot = _make_slot()
	add_child(_weapon_slot)
	_weapon_icon = Sprite2D.new()
	_weapon_icon.centered = true
	_weapon_slot.add_child(_weapon_icon)

	_armor_slot.mouse_entered.connect(func(): _show_tooltip(GameManager.armor, _armor_slot))
	_armor_slot.mouse_exited.connect(_hide_tooltip)
	_weapon_slot.mouse_entered.connect(func(): _show_tooltip(GameManager.weapon, _weapon_slot))
	_weapon_slot.mouse_exited.connect(_hide_tooltip)

	# 中央通知（双行轮换：新消息上行，上一条下沉）
	_notify_new = _make_notify_label()
	_notify_old = _make_notify_label()
	add_child(_notify_new)
	add_child(_notify_old)

	_pop_label = Label.new()
	_pop_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pop_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	add_child(_pop_label)

	_btn_chat = _make_bar_button(R_CHAT, _focus_chat)
	add_child(_btn_chat)
	_btn_ach = _make_bar_button(R_ACH, _toggle_achievement_panel)
	add_child(_btn_ach)
	_btn_help = _make_bar_button(R_HELP, _toggle_help_panel)
	add_child(_btn_help)
	_btn_mute = _make_bar_button(R_MUTE_ON, _toggle_mute)
	add_child(_btn_mute)
	_refresh_mute_icon()


func _make_notify_label() -> Label:
	var label := Label.new()
	label.text = ""
	label.visible = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.6))
	return label


func _make_slot() -> PanelContainer:
	var slot := PanelContainer.new()
	slot.custom_minimum_size = Vector2(40, 40)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.18, 0.18, 0.18, 0.9)
	style.border_color = Color(0.45, 0.45, 0.45)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	slot.add_theme_stylebox_override("panel", style)
	return slot


func _make_bar_button(region: Rect2, callback: Callable) -> TextureButton:
	var btn := TextureButton.new()
	btn.texture_normal = _region(region)
	btn.custom_minimum_size = Vector2(34, 34)
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.pressed.connect(callback)
	return btn


# ---------- 装备槽 tooltip ----------

func _build_tooltip() -> void:
	_tooltip = PanelContainer.new()
	_tooltip.visible = false
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.12, 0.12, 0.95)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.5, 0.5, 0.5)
	sb.set_content_margin_all(6)
	_tooltip.add_theme_stylebox_override("panel", sb)
	_tooltip_label = RichTextLabel.new()
	_tooltip_label.bbcode_enabled = true
	_tooltip_label.fit_content = true
	_tooltip_label.scroll_active = false
	_tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_label.custom_minimum_size = Vector2(170, 0)
	_tooltip_label.add_theme_font_size_override("normal_font_size", 12)
	_tooltip.add_child(_tooltip_label)
	add_child(_tooltip)


func _show_tooltip(kind: int, slot: PanelContainer) -> void:
	if kind == 0:
		return
	var name := Types.get_item_display_name(kind)
	if name.is_empty():
		return
	var quality: Array = Types.item_quality(kind)
	var quality_name := String(quality[0])
	var color_hex: String = (quality[1] as Color).to_html(false)
	var lines: Array[String] = ["[color=#%s]%s[/color]" % [color_hex, name]]
	var stat := Types.item_stat_line(kind)
	if stat.is_empty():
		lines.append("[color=#9a9a9a]%s[/color]" % quality_name)
	else:
		lines.append("[color=#9a9a9a]%s · %s[/color]" % [quality_name, stat])
	var desc := Types.get_item_description(kind)
	if not desc.is_empty():
		lines.append("[color=#888888]%s[/color]" % desc)
	_tooltip_label.text = "\n".join(lines)
	_tooltip.visible = true
	_tooltip.reset_size()
	_tooltip.position = Vector2(slot.position.x, slot.position.y - _tooltip.size.y - 6)


func _hide_tooltip() -> void:
	if _tooltip:
		_tooltip.visible = false


func _focus_chat() -> void:
	_chat_input.grab_focus()


func _toggle_mute() -> void:
	AudioManager.set_enabled(not AudioManager.enabled)
	_refresh_mute_icon()


func _refresh_mute_icon() -> void:
	if _btn_mute:
		_btn_mute.texture_normal = _region(R_MUTE_ON if AudioManager.enabled else R_MUTE_OFF)


# ---------- 帮助面板 ----------

func _build_help_panel() -> void:
	_help_panel = PanelContainer.new()
	_help_panel.custom_minimum_size = Vector2(420, 220)
	_help_panel.visible = false
	add_child(_help_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_help_panel.add_child(box)

	var title := Label.new()
	title.text = "如何游戏"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var lines := [
		"左键点击：移动 / 攻击 / 拾取",
		"W A S D 或方向键：移动",
		"空格：攻击目标",
		"Enter：打开聊天输入",
		"角色进度会自动保存",
	]
	for line in lines:
		var l := Label.new()
		l.text = line
		box.add_child(l)

	var close := Button.new()
	close.text = "关闭"
	close.pressed.connect(func(): _help_panel.visible = false)
	box.add_child(close)

	var links := HBoxContainer.new()
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	links.add_theme_constant_override("separation", 12)
	var btn_credits := Button.new()
	btn_credits.text = "Credits"
	btn_credits.pressed.connect(_toggle_credits)
	var btn_about := Button.new()
	btn_about.text = "About"
	btn_about.pressed.connect(_toggle_about)
	var btn_settings := Button.new()
	btn_settings.text = "Settings"
	btn_settings.pressed.connect(_toggle_settings)
	links.add_child(btn_credits)
	links.add_child(btn_about)
	links.add_child(btn_settings)
	box.add_child(links)


func _toggle_help_panel() -> void:
	_help_panel.visible = not _help_panel.visible


# ---------- Credits / About 弹页 ----------

func _build_info_panels() -> void:
	_credits_panel = _make_info_panel("Credits", [
		"Made for Mozilla by Little Workshop",
		"Pixels by Guillaume Lecollinet",
		"Code by Franck Lecollinet",
		"Music by Gyrowolf, Dayjo, Freakified & Camoshark",
		"Socket.IO upgrade by Adrian Nenu",
		"",
		"Godot 4.7 remake (unofficial fan project)",
	], Vector2(460, 250))
	_about_panel = _make_info_panel("What is BrowserQuest?", [
		"BrowserQuest is a multiplayer game inviting you to explore a world of adventure from your Web browser.",
		"",
		"This demo is powered by HTML5 and WebSockets, which allow for real-time gaming and apps on the Web.",
		"",
		"BrowserQuest is available on Firefox, Chrome, Safari as well as iOS devices and Firefox for Android.",
		"",
		"Source: github.com/mozilla/BrowserQuest",
	], Vector2(460, 250))


func _make_info_panel(title: String, body_lines: Array, min_size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = min_size
	panel.visible = false
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)

	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(420, 0)
	body.text = "\n".join(body_lines)
	box.add_child(body)

	var close := Button.new()
	close.text = "关闭"
	close.pressed.connect(func(): panel.visible = false)
	box.add_child(close)
	return panel


func _open_info_panel(panel: PanelContainer) -> void:
	_help_panel.visible = false
	_credits_panel.visible = false
	_about_panel.visible = false
	if _settings_panel:
		_settings_panel.visible = false
	panel.visible = true


func _toggle_credits() -> void:
	if _credits_panel.visible:
		_credits_panel.visible = false
	else:
		_open_info_panel(_credits_panel)


func _toggle_about() -> void:
	if _about_panel.visible:
		_about_panel.visible = false
	else:
		_open_info_panel(_about_panel)


# ---------- 设置面板 ----------

func _toggle_settings() -> void:
	if _settings_panel.visible:
		_settings_panel.visible = false
	else:
		_open_info_panel(_settings_panel)


func _build_settings_panel() -> void:
	_settings_panel = PanelContainer.new()
	_settings_panel.custom_minimum_size = Vector2(460, 270)
	_settings_panel.visible = false
	add_child(_settings_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_settings_panel.add_child(box)

	var title := Label.new()
	title.text = "设置"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_settings_enabled = CheckBox.new()
	_settings_enabled.text = "启用声音"
	_settings_enabled.button_pressed = AudioManager.enabled
	_settings_enabled.toggled.connect(_on_settings_enabled)
	box.add_child(_settings_enabled)

	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 10)
	var vol_label := Label.new()
	vol_label.text = "音量"
	_settings_volume = HSlider.new()
	_settings_volume.min_value = -40.0
	_settings_volume.max_value = 0.0
	_settings_volume.step = 1.0
	_settings_volume.value = AudioManager.volume_db
	_settings_volume.custom_minimum_size = Vector2(260, 0)
	_settings_volume.value_changed.connect(_on_settings_volume)
	vol_row.add_child(vol_label)
	vol_row.add_child(_settings_volume)
	box.add_child(vol_row)

	var url_label := Label.new()
	url_label.text = "服务端地址"
	box.add_child(url_label)
	_settings_url = LineEdit.new()
	_settings_url.text = NetworkManager.get_server_url()
	box.add_child(_settings_url)

	var save_row := HBoxContainer.new()
	save_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var save := Button.new()
	save.text = "保存地址"
	save.pressed.connect(_on_save_server_url)
	save_row.add_child(save)
	box.add_child(save_row)

	_settings_url_status = Label.new()
	_settings_url_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_settings_url_status)

	var close := Button.new()
	close.text = "关闭"
	close.pressed.connect(func(): _settings_panel.visible = false)
	box.add_child(close)


func _on_settings_enabled(on: bool) -> void:
	AudioManager.set_enabled(on)
	_refresh_mute_icon()


func _on_settings_volume(db: float) -> void:
	AudioManager.set_volume(db)


func _on_save_server_url() -> void:
	NetworkManager.set_server_url(_settings_url.text)
	_settings_url.text = NetworkManager.get_server_url()
	_settings_url_status.text = "已保存，下次连接生效"


# ---------- 聊天 ----------

func _build_chat() -> void:
	_chat_history = RichTextLabel.new()
	_chat_history.bbcode_enabled = true
	_chat_history.scroll_following = true
	_chat_history.fit_content = false
	add_child(_chat_history)

	_chat_input = LineEdit.new()
	_chat_input.placeholder_text = "按 Enter 聊天…"
	_chat_input.text_submitted.connect(_on_chat_submitted)
	_chat_input.focus_entered.connect(func(): chat_focused = true)
	_chat_input.focus_exited.connect(func(): chat_focused = false)
	add_child(_chat_input)


# ---------- 成就 ----------

func _build_achievements() -> void:
	_ach_panel = PanelContainer.new()
	_ach_panel.position = Vector2(12, 60)
	_ach_panel.custom_minimum_size = Vector2(500, 420)
	_ach_panel.visible = false
	add_child(_ach_panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	_ach_panel.add_child(root)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(470, 350)
	root.add_child(scroll)

	_ach_list = RichTextLabel.new()
	_ach_list.bbcode_enabled = true
	_ach_list.fit_content = true
	_ach_list.custom_minimum_size = Vector2(460, 340)
	scroll.add_child(_ach_list)

	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(nav)
	_ach_prev = Button.new()
	_ach_prev.text = "< 上一页"
	_ach_next = Button.new()
	_ach_next.text = "下一页 >"
	_ach_count = Label.new()
	nav.add_child(_ach_prev)
	nav.add_child(_ach_count)
	nav.add_child(_ach_next)
	_ach_prev.pressed.connect(_ach_prev_page)
	_ach_next.pressed.connect(_ach_next_page)


func _toggle_achievement_panel() -> void:
	_ach_open = not _ach_open
	_ach_panel.visible = _ach_open
	if _ach_open:
		_refresh_achievement_list()


func _ach_prev_page() -> void:
	_ach_page -= 1
	_refresh_achievement_list()


func _ach_next_page() -> void:
	_ach_page += 1
	_refresh_achievement_list()


func _refresh_achievement_list(_id: int = -1, _name: String = "", _desc: String = "") -> void:
	var unlocked: Array = AchievementTracker.get_unlocked_ids()
	if _btn_ach:
		_btn_ach.tooltip_text = "成就 %d/%d" % [unlocked.size(), Achievements.LIST.size()]
	if _ach_list == null:
		return
	var keys: Array = Achievements.LIST.keys()
	var total: int = keys.size()
	var pages: int = maxi(ceili(total / ACH_PAGE_SIZE), 1)
	_ach_page = clampi(_ach_page, 0, pages - 1)
	var start: int = _ach_page * ACH_PAGE_SIZE
	var slice: Array = keys.slice(start, mini(start + ACH_PAGE_SIZE, total))

	var lines: Array[String] = []
	for key in slice:
		var def: Dictionary = Achievements.LIST[key]
		var aid: int = int(def.get("id", 0))
		var is_unlocked: bool = unlocked.has(aid)
		var hidden: bool = bool(def.get("hidden", false))
		if is_unlocked:
			lines.append("[color=#ffd76a]%d. %s[/color]\n%s" % [aid, String(def.get("name", "")), String(def.get("desc", ""))])
		elif hidden:
			lines.append("[color=#777777]%d. ???[/color]\n[color=#777777]隐藏成就[/color]" % aid)
		else:
			lines.append("[color=#999999]%d. %s[/color]\n%s" % [aid, String(def.get("name", "")), String(def.get("desc", ""))])
	_ach_list.text = "\n\n".join(lines)

	if _ach_count:
		_ach_count.text = "%d/%d · 第 %d/%d 页" % [unlocked.size(), total, _ach_page + 1, pages]
	if _ach_prev:
		_ach_prev.disabled = _ach_page <= 0
	if _ach_next:
		_ach_next.disabled = _ach_page >= pages - 1


# ---------- 遮罩 ----------

func _build_overlay() -> void:
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(0, 0, 0, 0.7)
	_overlay.visible = false
	add_child(_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	_overlay_label = Label.new()
	_overlay_label.text = "与服务器的连接已断开或超时"
	_overlay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_overlay_label)

	_overlay_button = Button.new()
	_overlay_button.text = "返回登录"
	_overlay_button.pressed.connect(_back_to_login)
	box.add_child(_overlay_button)


func _build_death_overlay() -> void:
	_death_overlay = ColorRect.new()
	_death_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_overlay.color = Color(0, 0, 0, 0.78)
	_death_overlay.visible = false
	add_child(_death_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_overlay.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	var label := Label.new()
	label.text = "你已阵亡"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)

	_death_button = Button.new()
	_death_button.text = "重生"
	_death_button.pressed.connect(_on_respawn_pressed)
	box.add_child(_death_button)


func _on_player_dead(_id: int) -> void:
	if _death_overlay:
		_death_overlay.visible = true


func _on_respawn_pressed() -> void:
	AchievementTracker.note_revive()
	NetworkManager.respawn()


func _hide_death_overlay(_id: int = -1, _name: String = "", _x: int = 0, _y: int = 0, _hp: int = 0) -> void:
	if _death_overlay:
		_death_overlay.visible = false


func _build_achievement_toast() -> void:
	_ach_label = Label.new()
	_ach_label.position = Vector2(660, 16)
	_ach_label.add_theme_font_size_override("font_size", 18)
	_ach_label.modulate = Color(1, 1, 1, 0)
	_ach_label.z_index = 30
	add_child(_ach_label)


func _on_achievement_unlocked(_id: int, name: String, desc: String) -> void:
	_ach_label.text = "成就解锁：%s — %s" % [name, desc]
	if _ach_tween and _ach_tween.is_valid():
		_ach_tween.kill()
	_ach_tween = create_tween()
	_ach_tween.tween_property(_ach_label, "modulate:a", 1.0, 0.2)
	_ach_tween.tween_interval(3.0)
	_ach_tween.tween_property(_ach_label, "modulate:a", 0.0, 0.4)


# ---------- 状态刷新 ----------

func _refresh_hp() -> void:
	var max_hp: int = GameManager.max_hp
	var hp: int = GameManager.hp
	_hp_label.text = "%d/%d" % [hp, max_hp]
	var ratio: float = 1.0 if max_hp <= 0 else clampf(float(hp) / max_hp, 0.0, 1.0)
	_hp_fill.size.x = 160.0 * ratio
	# 原版血条填充恒为红色 #d83939（受伤时白色闪烁，暂未移植闪烁）。
	_hp_fill.color = Color("d83939")


func _refresh_population() -> void:
	_pop_label.text = "World %d · Total %d" % [GameManager.world_players, GameManager.total_players]


# ---------- 在线人数弹窗 ----------

func _build_population_popup() -> void:
	_pop_panel = PanelContainer.new()
	_pop_panel.visible = false
	_pop_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.12, 0.12, 0.95)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.5, 0.5, 0.5)
	sb.set_content_margin_all(8)
	_pop_panel.add_theme_stylebox_override("panel", sb)
	_pop_text = Label.new()
	_pop_panel.add_child(_pop_text)
	add_child(_pop_panel)

	_pop_label.mouse_filter = Control.MOUSE_FILTER_STOP
	_pop_label.gui_input.connect(_on_pop_label_input)


func _on_pop_label_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_toggle_population_popup()


func _toggle_population_popup() -> void:
	_pop_panel.visible = not _pop_panel.visible
	if not _pop_panel.visible:
		return
	_pop_text.text = "This world: %d players\nTotal: %d players" % [
		GameManager.world_players, GameManager.total_players]
	_pop_panel.reset_size()
	_pop_panel.position = Vector2(
		_pop_label.position.x + _pop_label.size.x - _pop_panel.size.x,
		_pop_label.position.y - _pop_panel.size.y - 6)


## 底栏中央通知：双行轮换（新消息上行，上一条下沉），5 秒后整体淡出。
func show_notification(message: String) -> void:
	if _notify_new == null or message.is_empty():
		return
	_notify_old.text = _notify_new.text
	_notify_old.visible = not _notify_old.text.is_empty()
	_notify_old.modulate = Color.WHITE
	_notify_new.text = message
	_notify_new.visible = true
	_notify_new.modulate = Color.WHITE
	if _notify_tween and _notify_tween.is_valid():
		_notify_tween.kill()
	_notify_tween = create_tween()
	_notify_tween.tween_interval(5.0)
	_notify_tween.tween_property(_notify_new, "modulate:a", 0.0, 0.5)
	_notify_tween.tween_property(_notify_old, "modulate:a", 0.0, 0.5)
	_notify_tween.tween_callback(_hide_notifications)


func _hide_notifications() -> void:
	if _notify_new:
		_notify_new.visible = false
	if _notify_old:
		_notify_old.visible = false


func _on_kill_notify(kind: int) -> void:
	var msg := _kill_message(kind)
	if not msg.is_empty():
		Events.notify.emit(msg)


func _kill_message(kind: int) -> String:
	if kind == Types.Entities.BOSS:
		return "You killed the skeleton king"
	var name := Types.get_kill_display_name(kind)
	if name.is_empty():
		return ""
	var first := name.substr(0, 1).to_lower()
	var article := "an" if "aeiou".contains(first) else "a"
	return "You killed %s %s" % [article, name]


func _on_health(_points: int, _is_regen: bool) -> void:
	_refresh_hp()


func _on_max_hp(_value: int) -> void:
	_refresh_hp()


func _on_population(_world: int, _total: int) -> void:
	_refresh_population()


func _on_chat(player_id: int, text: String) -> void:
	var name := GameManager.lookup_name(player_id)
	if name.is_empty():
		name = str(player_id)
	_chat_history.append_text("[color=#9ecbff]%s[/color]: %s\n" % [name, text])


func _on_equipment_changed(_player_id: int, _item_kind: int) -> void:
	_refresh_equipment()


func _refresh_equipment() -> void:
	_set_icon(_armor_icon, GameManager.armor)
	_set_icon(_weapon_icon, GameManager.weapon)


func _set_icon(sprite: Sprite2D, kind: int) -> void:
	if sprite == null:
		return
	var name := Types.get_kind_name(kind)
	if name.is_empty():
		sprite.texture = null
		return

	# 优先使用底栏专用物品图标 item-<名称>.png（单帧横排表，取 idle 首帧）。
	var item_data: Dictionary = SpriteData.get_sprite("item-" + name)
	var tex: Texture2D = item_data.get("texture")
	if tex:
		var anim := "idle" if SpriteData.has_animation(item_data, "idle") else "idle_down"
		sprite.texture = tex
		sprite.region_enabled = true
		sprite.region_rect = SpriteData.get_frame_rect(item_data, anim, 0)
		sprite.scale = Vector2(0.83, 0.83)
		return

	# 回退：物品图标缺失时用实体精灵 idle_down 首帧。
	var ent: Dictionary = SpriteData.get_sprite(name)
	tex = ent.get("texture")
	if tex:
		sprite.texture = tex
		sprite.region_enabled = true
		sprite.region_rect = SpriteData.get_frame_rect(ent, "idle_down", 0)
		sprite.scale = Vector2(0.83, 0.83)
	else:
		sprite.texture = null
		sprite.region_enabled = false


func _on_connection_lost() -> void:
	if _overlay == null:
		return
	_overlay.visible = true
	_overlay_label.text = "连接已断开，正在尝试重连…"


func _on_reconnect_retry(attempt: int, max: int) -> void:
	if _overlay == null:
		return
	_overlay.visible = true
	_overlay_label.text = "连接已断开，正在第 %d/%d 次重连…" % [attempt, max]


func _on_reconnect_failed() -> void:
	if _overlay == null:
		return
	_overlay.visible = true
	_overlay_label.text = "重连失败，请返回登录"


func _on_connected() -> void:
	if _overlay == null:
		return
	_overlay.visible = false


func _back_to_login() -> void:
	get_tree().change_scene_to_file("res://scene/login.tscn")


func _on_chat_submitted(text: String) -> void:
	var trimmed := text.strip_edges()
	if not trimmed.is_empty():
		NetworkManager.send_chat(trimmed)
	_chat_input.text = ""
	_chat_input.release_focus()

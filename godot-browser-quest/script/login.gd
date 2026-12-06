extends Node2D
## 登录场景：创建角色 / 读档继续 / 删除角色确认 三态切换。
## 角色进度只存本地（昵称 + 成就），服务端每次连接均为新角色。

enum State { CREATE, LOAD, CONFIRM }

@onready var _control: Control = $Control
@onready var _name_edit: LineEdit = $Control/LineEdit
@onready var _status: Label = $Control/Label
@onready var _legacy_button: TextureButton = $Control/TextureButton
@onready var _legacy_or: Label = $Control/Label3
@onready var _legacy_new: Label = $Control/Label2
@onready var _legacy_avatar: TextureRect = $Control/TextureRect

const SETTINGS_PATH: String = "user://settings.cfg"
const SHEET: String = "res://sprite/spritesheet.png"
# 按钮图集区域（×3 原图，对齐原版 CSS .play/.delete 帧）
const REG_PLAY: Rect2 = Rect2(687, 0, 375, 153)
const REG_PLAY_PRESS: Rect2 = Rect2(687, 459, 375, 153)
const REG_DELETE: Rect2 = Rect2(687, 153, 375, 153)
const REG_DELETE_PRESS: Rect2 = Rect2(0, 2178, 375, 153)

var _pending_name: String = ""
var _entered: bool = false
var _state: int = State.CREATE

var _panel_create: VBoxContainer
var _panel_load: VBoxContainer
var _panel_confirm: VBoxContainer
var _create_edit: LineEdit
var _server_edit: LineEdit
var _load_name_label: Label
var _load_avatar: TextureRect


func _ready() -> void:
	Events.handshake_ready.connect(_on_handshake_ready)
	Events.welcome.connect(_on_welcome)
	Events.disconnected.connect(_on_disconnected)

	_hide_legacy_nodes()
	_build_panels()

	if _load_saved_name().is_empty():
		_show_create("")
	else:
		_show_load()


# ---------- 界面构建 ----------

func _hide_legacy_nodes() -> void:
	if _name_edit:
		_name_edit.visible = false
	if _legacy_button:
		_legacy_button.visible = false
	if _legacy_or:
		_legacy_or.visible = false
	if _legacy_new:
		_legacy_new.visible = false
	if _legacy_avatar:
		_legacy_avatar.visible = false
	if _status:
		_status.visible = false


func _build_panels() -> void:
	_panel_create = _make_panel()
	_panel_load = _make_panel()
	_panel_confirm = _make_panel()

	# 创建角色
	var create_title := _make_label("A Massively Multiplayer Adventure", 30, HORIZONTAL_ALIGNMENT_CENTER)
	_panel_create.add_child(create_title)
	_create_edit = LineEdit.new()
	_create_edit.max_length = 15
	_create_edit.placeholder_text = "Name your character"
	_create_edit.text_submitted.connect(func(_t: String): _on_create_pressed())
	_style_input(_create_edit)
	_panel_create.add_child(_create_edit)
	_server_edit = LineEdit.new()
	_server_edit.placeholder_text = "Server address (host:port)"
	_server_edit.text = NetworkManager.get_server_url()
	_style_input(_server_edit)
	_panel_create.add_child(_server_edit)
	var play := _make_sprite_button("play", _on_create_pressed)
	_panel_create.add_child(play)

	# 读档继续（原版与创建态共用同一个 PLAY 像素按钮）
	var load_title := _make_label("Load your character", 30, HORIZONTAL_ALIGNMENT_CENTER)
	_panel_load.add_child(load_title)
	_load_avatar = _make_avatar()
	_panel_load.add_child(_load_avatar)
	_load_name_label = _make_label("", 24, HORIZONTAL_ALIGNMENT_CENTER)
	_panel_load.add_child(_load_name_label)
	var cont := _make_sprite_button("play", _on_continue_pressed)
	_panel_load.add_child(cont)
	var links := HBoxContainer.new()
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	links.add_theme_constant_override("separation", 28)
	links.add_child(_make_link_button("create a new character", func(): _show_create("")))
	links.add_child(_make_link_button("delete character", _show_confirm))
	_panel_load.add_child(links)

	# 删除确认
	var confirm_title := _make_label("Delete your character?", 30, HORIZONTAL_ALIGNMENT_CENTER)
	_panel_confirm.add_child(confirm_title)
	var warn := _make_label("All your items and achievements will be lost.\nAre you sure you wish to continue?", 18, HORIZONTAL_ALIGNMENT_CENTER, Color(0.216, 0.216, 0.216), false)
	_panel_confirm.add_child(warn)
	var del := _make_sprite_button("delete", _on_delete_confirmed)
	_panel_confirm.add_child(del)
	var cancel := _make_link_button("Cancel", _show_load)
	_panel_confirm.add_child(cancel)


func _make_panel() -> VBoxContainer:
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 14)
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	var vp := get_viewport().get_visible_rect().size
	if vp.x < 10 or vp.y < 10:
		vp = Vector2(1920, 1080)
	panel.position = Vector2((vp.x - 420.0) / 2.0, vp.y * 0.38)
	panel.custom_minimum_size = Vector2(420, 0)
	_control.add_child(panel)
	return panel


func _style_input(le: LineEdit) -> void:
	le.alignment = HORIZONTAL_ALIGNMENT_CENTER
	le.custom_minimum_size = Vector2(300, 0)
	le.add_theme_font_size_override("font_size", 20)
	le.add_theme_color_override("font_color", Color(0.216, 0.216, 0.216))
	le.add_theme_color_override("placeholder_font_color", Color(0.55, 0.53, 0.47))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0, 0, 0, 0.05)
	normal.set_border_width_all(2)
	normal.border_color = Color(0.698, 0.686, 0.608)
	normal.set_content_margin_all(8)
	var focus := normal.duplicate() as StyleBoxFlat
	focus.bg_color = Color(0, 0, 0, 0.1)
	focus.border_color = Color(0.216, 0.216, 0.216)
	le.add_theme_stylebox_override("normal", normal)
	le.add_theme_stylebox_override("focus", focus)


func _make_sprite_button(kind: String, cb: Callable) -> TextureButton:
	var normal_reg: Rect2
	var press_reg: Rect2
	if kind == "delete":
		normal_reg = REG_DELETE
		press_reg = REG_DELETE_PRESS
	else:
		normal_reg = REG_PLAY
		press_reg = REG_PLAY_PRESS

	var normal := AtlasTexture.new()
	normal.atlas = load(SHEET)
	normal.region = normal_reg
	var pressed := AtlasTexture.new()
	pressed.atlas = load(SHEET)
	pressed.region = press_reg

	var btn := TextureButton.new()
	btn.texture_normal = normal
	btn.texture_hover = normal
	btn.texture_pressed = pressed
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.custom_minimum_size = Vector2(250, 102)
	btn.pressed.connect(cb)
	return btn


func _make_link_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color(0.216, 0.216, 0.216))
	b.add_theme_color_override("font_hover_color", Color(0.847, 0.224, 0.224))
	b.pressed.connect(cb)
	return b


func _make_label(text: String, size: int, align: HorizontalAlignment, color: Color = Color(0.216, 0.216, 0.216), outlined: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outlined:
		l.add_theme_color_override("font_outline_color", Color(0.216, 0.216, 0.216))
		l.add_theme_constant_override("outline_size", 2)
	return l


## 读档页角色预览：默认布甲正面待机帧（与本地玩家初始外观一致）。
func _make_avatar() -> TextureRect:
	var sprite := SpriteData.get_sprite("clotharmor")
	var rect := SpriteData.get_frame_rect(sprite, "idle_down", 0)
	var atlas := AtlasTexture.new()
	atlas.atlas = sprite.get("texture")
	atlas.region = rect
	var tr := TextureRect.new()
	tr.texture = atlas
	tr.custom_minimum_size = Vector2(96, 96)
	tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return tr


# ---------- 状态切换 ----------

func _show_create(preload_name: String) -> void:
	_state = State.CREATE
	if _create_edit:
		_create_edit.text = preload_name
	_apply_state()


func _show_load() -> void:
	_state = State.LOAD
	if _load_name_label:
		_load_name_label.text = _load_saved_name()
	_apply_state()


func _show_confirm() -> void:
	_state = State.CONFIRM
	_apply_state()


func _apply_state() -> void:
	_panel_create.visible = _state == State.CREATE
	_panel_load.visible = _state == State.LOAD
	_panel_confirm.visible = _state == State.CONFIRM


# ---------- 动作 ----------

func _on_create_pressed() -> void:
	if _entered:
		return
	var name := _create_edit.text.strip_edges()
	if name.is_empty():
		_set_status("请输入角色名")
		return
	_pending_name = name.substr(0, 15)
	GameManager.player_name = _pending_name
	_save_saved_name(_pending_name)
	var server_url: String = _server_edit.text.strip_edges()
	_set_status("正在连接服务器…")
	NetworkManager.connect_server(server_url)


func _on_continue_pressed() -> void:
	if _entered:
		return
	var name := _load_saved_name()
	if name.is_empty():
		_show_create("")
		return
	_pending_name = name
	GameManager.player_name = name
	_set_status("正在连接服务器…")
	NetworkManager.connect_server()


func _on_delete_confirmed() -> void:
	_clear_saved_character()
	_show_create("")


func _on_handshake_ready() -> void:
	_set_status("正在进入世界…")


func _on_welcome(_id: int, _name: String, _x: int, _y: int, _hp: int) -> void:
	if _entered:
		return
	_entered = true
	GameManager.player_name = _pending_name
	_save_saved_name(_pending_name)
	get_tree().change_scene_to_file("res://scene/game.tscn")


func _on_disconnected() -> void:
	if not _entered:
		_set_status("连接已断开，请重试")


# ---------- 本地存档 ----------

func _load_saved_name() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		return String(cfg.get_value("player", "name", ""))
	return ""


func _save_saved_name(name: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("player", "name", name)
	cfg.save(SETTINGS_PATH)


func _clear_saved_character() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.erase_section("player")
	cfg.save(SETTINGS_PATH)
	AchievementTracker.clear_all()


func _set_status(text: String) -> void:
	if not _status:
		return
	_status.text = text
	_status.visible = not text.is_empty()
	if _status.visible:
		_status.add_theme_font_size_override("font_size", 18)
		_status.add_theme_color_override("font_color", Color(0.216, 0.216, 0.216))

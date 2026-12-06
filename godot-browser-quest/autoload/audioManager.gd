extends Node
## 音效播放管理：按文件名（stem）复用 AudioStreamPlayer 池播放 res://audio/<stem>.ogg。

const POOL_SIZE: int = 6
const AUDIO_DIR: String = "res://audio/"
const MUSIC_DIR: String = "res://audio/music/"
const SETTINGS_PATH: String = "user://settings.cfg"

var _players: Array[AudioStreamPlayer] = []
var _next: int = 0
var _music_player: AudioStreamPlayer
var _current_music: String = ""
var enabled: bool = true
var volume_db: float = 0.0


func _ready() -> void:
	_load_settings()
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.volume_db = volume_db
		add_child(p)
		_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = volume_db
	add_child(_music_player)

	Events.attack.connect(_on_attack)
	Events.kill.connect(_on_kill)
	Events.chat.connect(_on_chat)
	Events.teleport.connect(_on_teleport)
	Events.damage.connect(_on_damage)
	Events.health.connect(_on_health)
	Events.destroy.connect(_on_destroy)


func _on_attack(_attacker: int, _target: int) -> void:
	play_sound("hit1" if randf() < 0.5 else "hit2")


func _on_kill(_mob_kind: int) -> void:
	play_sound("kill1" if randf() < 0.5 else "kill2")


func _on_chat(_player_id: int, _text: String) -> void:
	play_sound("chat")


func _on_teleport(_id: int, _x: int, _y: int) -> void:
	play_sound("teleport")


func _on_damage(_id: int, _dmg: int) -> void:
	play_sound("hurt")


func _on_health(_points: int, is_regen: bool) -> void:
	if not is_regen:
		play_sound("heal")


func _on_destroy(_id: int) -> void:
	play_sound("death")


func set_enabled(value: bool) -> void:
	enabled = value
	if _music_player:
		if enabled:
			_resume_music()
		else:
			_music_player.stop()
	_save_settings()


func set_volume(db: float) -> void:
	volume_db = db
	for p in _players:
		p.volume_db = db
	if _music_player:
		_music_player.volume_db = db
	_save_settings()


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		enabled = bool(cfg.get_value("audio", "enabled", true))
		volume_db = float(cfg.get_value("audio", "volume_db", 0.0))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio", "enabled", enabled)
	cfg.set_value("audio", "volume_db", volume_db)
	cfg.save(SETTINGS_PATH)


## 按区域 id 切换背景音乐；缺对应文件时静默停止。BGM 文件约定为 audio/music/<id>.ogg，循环播放。
func play_music(id: String) -> void:
	if id == _current_music:
		return
	_current_music = id
	if not enabled or id.is_empty() or _music_player == null:
		_music_player.stop()
		return
	_apply_music(id)


func _resume_music() -> void:
	if _current_music.is_empty() or _music_player == null:
		return
	_apply_music(_current_music)


func _apply_music(id: String) -> void:
	var path := MUSIC_DIR + id + ".ogg"
	if not ResourceLoader.exists(path):
		_music_player.stop()
		return
	var stream := load(path) as AudioStreamOggVorbis
	if stream == null:
		_music_player.stop()
		return
	stream.loop = true
	_music_player.stream = stream
	_music_player.play()


## 播放指定音效（不带扩展名），如 "hit1"、"loot"、"chest"。
func play_sound(stem: String) -> void:
	if not enabled or stem.is_empty():
		return
	var path := AUDIO_DIR + stem + ".ogg"
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = stream
	p.play()

extends Node
## 网络连接与协议收发：负责连接 Socket.IO、解析服务端消息并通过 Events 总线分发，
## 同时封装客户端 -> 服务端的出站消息。

@onready var client: SocketIO = $SocketIO

const SETTINGS_PATH: String = "user://settings.cfg"
const DEFAULT_URL: String = "http://127.0.0.1:8000"

var base_url: String = DEFAULT_URL
var is_connected: bool = false
var is_timeout: bool = false

const MAX_RETRIES: int = 5
const RETRY_DELAY: float = 2.0

var _intentional: bool = false
var _retry_count: int = 0
var _retry_timer: SceneTreeTimer


func _ready() -> void:
	# 信号在 networkManager.tscn 中已接线到本节点方法。
	base_url = _load_server_url()


# ---------- 连接管理 ----------

func connect_server(url: String = "") -> void:
	if not url.is_empty():
		set_server_url(url)
	_intentional = false
	_retry_count = 0
	client.base_url = base_url
	client.connect_socket()


func disconnect_server() -> void:
	_intentional = true
	if is_connected:
		client.disconnect_socket()


## 当前生效的服务端地址（归一化后）。
func get_server_url() -> String:
	return base_url


## 保存并生效新地址；空串回落到默认地址。
func set_server_url(raw: String) -> void:
	base_url = _normalize_url(raw)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("server", "url", base_url)
	cfg.save(SETTINGS_PATH)
	if client:
		client.base_url = base_url


func _load_server_url() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		return _normalize_url(String(cfg.get_value("server", "url", DEFAULT_URL)))
	return DEFAULT_URL


func _normalize_url(raw: String) -> String:
	var u := raw.strip_edges()
	if u.is_empty():
		return DEFAULT_URL
	if not u.begins_with("http://") and not u.begins_with("https://"):
		u = "http://" + u
	return u.rstrip("/")


## 死亡后重生：现有连接上重发 HELLO（服务端对 isDead 玩家放行二次握手）；未连接则走重连。
func respawn() -> void:
	if not is_connected:
		connect_server()
		return
	_send_hello()


# ---------- 重连 ----------

func _schedule_retry() -> void:
	if _retry_timer and _retry_timer.is_valid():
		_retry_timer.timeout.disconnect(_on_retry_timeout)
	_retry_timer = get_tree().create_timer(RETRY_DELAY)
	_retry_timer.timeout.connect(_on_retry_timeout, CONNECT_ONE_SHOT)


func _on_retry_timeout() -> void:
	_retry_count += 1
	Events.reconnect_retry.emit(_retry_count, MAX_RETRIES)
	client.connect_socket()


func _on_socket_connected(_ns: String) -> void:
	is_connected = true
	is_timeout = false
	_retry_count = 0
	GameManager.connected = true
	Events.connected.emit()
	print("[Network] connected to ", base_url)


func _on_socket_io_socket_disconnected() -> void:
	is_connected = false
	GameManager.connected = false
	Events.disconnected.emit()
	print("[Network] disconnected")
	if _intentional or not GameManager.auto_reconnect:
		return
	if _retry_count >= MAX_RETRIES:
		Events.reconnect_failed.emit()
		return
	_schedule_retry()


# ---------- 出站 ----------

func _send(data: Array) -> void:
	if is_connected:
		client.emit("message", data)


func send_hello(_name: String, armor: int, weapon: int) -> void:
	_send(Protocol.hello(_name, armor, weapon))


## 握手就绪后用本地存档的昵称/外观重发 HELLO（首次登录与断线重连共用）。
func _send_hello() -> void:
	send_hello(GameManager.player_name, GameManager.armor, GameManager.weapon)

func send_move(x: int, y: int) -> void:
	_send(Protocol.move(x, y))

func send_loot_move(x: int, y: int, item_id: int) -> void:
	_send(Protocol.loot_move(x, y, item_id))

func send_aggro(mob_id: int) -> void:
	_send(Protocol.aggro(mob_id))

func send_attack(mob_id: int) -> void:
	_send(Protocol.attack(mob_id))

func send_hit(mob_id: int) -> void:
	_send(Protocol.hit(mob_id))

func send_hurt(mob_id: int) -> void:
	_send(Protocol.hurt(mob_id))

func send_chat(text: String) -> void:
	_send(Protocol.chat(text))

func send_loot(item_id: int) -> void:
	_send(Protocol.loot(item_id))

func send_teleport(x: int, y: int) -> void:
	_send(Protocol.teleport(x, y))

func send_who(ids: Array) -> void:
	_send(Protocol.who(ids))

func send_zone() -> void:
	_send(Protocol.zone())

func send_open(chest_id: int) -> void:
	_send(Protocol.open(chest_id))

func send_check(id: int) -> void:
	_send(Protocol.check(id))


# ---------- 入站 ----------

func _on_event_received(event: String, data: Variant, _ns: String) -> void:
	if event != "message":
		push_warning("[Network] unknown event: " + event)
		return

	# 插件把事件载荷包成 [payload]，这里解包出真正的 payload。
	var payload: Variant = data
	if data is Array and data.size() == 1:
		payload = data[0]

	if payload is String:
		if payload == "go":
			Events.handshake_ready.emit()
			_send_hello()
		elif payload == "timeout":
			is_timeout = true
			push_warning("[Network] server timeout")
			Events.timeout.emit()
		return

	if payload is Array:
		_receive_message(payload)


func _receive_message(message: Array) -> void:
	if message.is_empty():
		return
	# 批量动作：首元素仍是数组
	if message[0] is Array:
		for action in message:
			if action is Array:
				_receive_action(action)
	else:
		_receive_action(message)


func _receive_action(data: Array) -> void:
	if not (data is Array) or data.is_empty():
		return
	var action: int = Protocol.as_int(data, 0)
	match action:
		Types.Messages.WELCOME:
			Events.welcome.emit(
				Protocol.as_int(data, 1), Protocol.as_string(data, 2),
				Protocol.as_int(data, 3), Protocol.as_int(data, 4),
				Protocol.as_int(data, 5))
		Types.Messages.SPAWN:
			_dispatch_spawn(data)
		Types.Messages.DESPAWN:
			Events.despawn.emit(Protocol.as_int(data, 1))
		Types.Messages.MOVE:
			Events.entity_move.emit(Protocol.as_int(data, 1), Protocol.as_int(data, 2), Protocol.as_int(data, 3))
		Types.Messages.LOOTMOVE:
			Events.loot_move.emit(Protocol.as_int(data, 1), Protocol.as_int(data, 2))
		Types.Messages.AGGRO:
			Events.aggro.emit(Protocol.as_int(data, 1))
		Types.Messages.ATTACK:
			Events.attack.emit(Protocol.as_int(data, 1), Protocol.as_int(data, 2))
		Types.Messages.HURT:
			Events.hurt.emit(Protocol.as_int(data, 1))
		Types.Messages.HEALTH:
			var regen: bool = data.size() > 2 and bool(data[2])
			Events.health.emit(Protocol.as_int(data, 1), regen)
		Types.Messages.CHAT:
			Events.chat.emit(Protocol.as_int(data, 1), Protocol.as_string(data, 2))
		Types.Messages.LOOT:
			Events.loot.emit(Protocol.as_int(data, 1))
		Types.Messages.OPEN:
			Events.open.emit(Protocol.as_int(data, 1))
		Types.Messages.EQUIP:
			Events.equip.emit(Protocol.as_int(data, 1), Protocol.as_int(data, 2))
		Types.Messages.DROP:
			var involved: Array = data[4] if data.size() > 4 and data[4] is Array else []
			Events.drop.emit(Protocol.as_int(data, 1), Protocol.as_int(data, 2), Protocol.as_int(data, 3), involved)
		Types.Messages.TELEPORT:
			Events.teleport.emit(Protocol.as_int(data, 1), Protocol.as_int(data, 2), Protocol.as_int(data, 3))
		Types.Messages.DAMAGE:
			Events.damage.emit(Protocol.as_int(data, 1), Protocol.as_int(data, 2))
		Types.Messages.POPULATION:
			Events.population.emit(Protocol.as_int(data, 1), Protocol.as_int(data, 2))
		Types.Messages.KILL:
			Events.kill.emit(Protocol.as_int(data, 1))
		Types.Messages.LIST:
			var ids: Array = data.slice(1)
			Events.entity_list.emit(ids)
		Types.Messages.DESTROY:
			Events.destroy.emit(Protocol.as_int(data, 1))
		Types.Messages.HP:
			Events.max_hp.emit(Protocol.as_int(data, 1))
		Types.Messages.BLINK:
			Events.blink.emit(Protocol.as_int(data, 1))
		_:
			push_warning("[Network] unhandled action %s (%s)" % [action, Types.get_message_name(action)])


func _dispatch_spawn(data: Array) -> void:
	var id: int = Protocol.as_int(data, 1)
	var kind: int = Protocol.as_int(data, 2)
	var x: int = Protocol.as_int(data, 3)
	var y: int = Protocol.as_int(data, 4)
	var payload: Dictionary = {"id": id, "kind": kind, "x": x, "y": y}

	if Types.is_item(kind):
		payload["category"] = "item"
	elif Types.is_chest(kind):
		payload["category"] = "chest"
	elif Types.is_player(kind):
		payload["category"] = "player"
		payload["name"] = Protocol.as_string(data, 5)
		payload["orientation"] = Protocol.as_int(data, 6, Types.Orientations.DOWN)
		payload["armor"] = Protocol.as_int(data, 7)
		payload["weapon"] = Protocol.as_int(data, 8)
		payload["target"] = Protocol.as_int(data, 9, -1) if data.size() > 9 else -1
	elif Types.is_mob(kind):
		payload["category"] = "mob"
		payload["orientation"] = Protocol.as_int(data, 5, Types.Orientations.DOWN)
		payload["target"] = Protocol.as_int(data, 6, -1) if data.size() > 6 else -1
	else:
		payload["category"] = "npc"
		payload["orientation"] = Protocol.as_int(data, 5, Types.Orientations.DOWN)

	Events.spawn.emit(payload)

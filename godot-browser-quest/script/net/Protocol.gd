class_name Protocol
extends RefCounted
## 客户端 -> 服务端消息编码（对齐 server/js/player.js 与 client/js/gameclient.js）。
## 每条消息首元素为消息类型号，其余为载荷字段。

static func hello(name: String, armor: int, weapon: int) -> Array:
	return [Types.Messages.HELLO, name, armor, weapon]

static func move(x: int, y: int) -> Array:
	return [Types.Messages.MOVE, x, y]

static func loot_move(x: int, y: int, item_id: int) -> Array:
	return [Types.Messages.LOOTMOVE, x, y, item_id]

static func aggro(mob_id: int) -> Array:
	return [Types.Messages.AGGRO, mob_id]

static func attack(mob_id: int) -> Array:
	return [Types.Messages.ATTACK, mob_id]

static func hit(mob_id: int) -> Array:
	return [Types.Messages.HIT, mob_id]

static func hurt(mob_id: int) -> Array:
	return [Types.Messages.HURT, mob_id]

static func chat(text: String) -> Array:
	return [Types.Messages.CHAT, text]

static func loot(item_id: int) -> Array:
	return [Types.Messages.LOOT, item_id]

static func teleport(x: int, y: int) -> Array:
	return [Types.Messages.TELEPORT, x, y]

static func who(ids: Array) -> Array:
	var msg: Array = ids.duplicate()
	msg.push_front(Types.Messages.WHO)
	return msg

static func zone() -> Array:
	return [Types.Messages.ZONE]

static func open(chest_id: int) -> Array:
	return [Types.Messages.OPEN, chest_id]

static func check(id: int) -> Array:
	return [Types.Messages.CHECK, id]


# 安全取值工具
static func as_int(arr: Array, idx: int, default: int = 0) -> int:
	if idx >= 0 and idx < arr.size():
		var v = arr[idx]
		if v is int or v is float:
			return int(v)
	return default

static func as_string(arr: Array, idx: int, default: String = "") -> String:
	if idx >= 0 and idx < arr.size():
		var v = arr[idx]
		if v is String:
			return v
	return default

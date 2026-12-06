extends Node
## 全局信号总线：网络层解析后通过这里广播给世界/实体/UI 模块。

# 连接与握手
signal connected
signal disconnected
signal handshake_ready          # 收到服务端 "go"，可发送 HELLO
signal welcome(id: int, name: String, x: int, y: int, hp: int)
signal timeout                  # 服务端下发 "timeout"（断线/超时）
signal reconnect_retry(attempt: int, max: int)   # 正在进行第 n 次自动重连
signal reconnect_failed          # 重连次数用尽，需手动返回登录

# 实体同步
signal spawn(payload: Dictionary)
signal despawn(id: int)
signal entity_move(id: int, x: int, y: int)
signal loot_move(id: int, item_id: int)
signal aggro(mob_id: int)
signal attack(attacker_id: int, target_id: int)
signal teleport(id: int, x: int, y: int)
signal equip(player_id: int, item_kind: int)
signal drop(mob_id: int, item_id: int, item_kind: int, involved: Array)
signal destroy(id: int)
signal blink(item_id: int)
signal loot(item_id: int)
signal open(chest_id: int)
signal entity_list(ids: Array)

# 状态与战斗
signal health(points: int, is_regen: bool)
signal max_hp(hp: int)
signal damage(id: int, dmg: int)
signal hurt(id: int)
signal kill(mob_kind: int)
signal player_dead(id: int)

# 社交与人口
signal chat(player_id: int, text: String)
signal population(world_players: int, total_players: int)
signal notify(message: String)

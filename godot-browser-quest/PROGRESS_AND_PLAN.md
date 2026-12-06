# BrowserQuest Godot 客户端 — 完成度评估与剩余工作计划

> 评估日期：2026-12-04
> 工程目录：`godot-browser-quest/`（Godot 4.7，GL Compatibility）
> 服务端：保留现有 Node.js + Socket.IO 4.8.3 服务端（`server/`，监听 127.0.0.1:8000，已验证可正常启动，5 个世界）
> 结论先行：**在本轮重构前，客户端完成度约 7%，处于“登录壳 + 网络枚举定义”阶段。**
> 本轮已完成阶段 0–3 与阶段 4 基础项，见文末「本轮实现状态（2026-12-04 更新）」。

---

## 0. 本轮实现状态（2026-12-04 更新）

### 已完成并通过无头校验 / 实机握手联调
- **工程规整**：`data/`（地图 + 71 份精灵 JSON）、`audio/`（18 个音效）资源拷入；`Events / GameManager / AudioManager / NetworkManager` 四个自动加载注册；脚本按 `data/net/world/entities/ui/game` 分层。
- **网络协议层**：连接/断线状态；服务端 `"go"` 握手；HELLO 封装；入站批量/单条拆分；WELCOME/SPAWN/DESPAWN/MOVE/LOOTMOVE/AGGRO/ATTACK/HURT/HEALTH/CHAT/LOOT/EQUIP/DROP/TELEPORT/DAMAGE/POPULATION/KILL/LIST/DESTROY/HP/BLINK/OPEN/CHECK 信号分发；出站 MOVE/LOOTMOVE/AGGRO/ATTACK/HIT/HURT/CHAT/LOOT/TELEPORT/WHO/ZONE/OPEN/CHECK 封装。
- **地图**：`world_client.json` 解析；碰撞/高原/高瓦/动画瓦/门/检查点数据结构；两层 TileMapLayer 绘制地面与高瓦；相机边界限制。
- **实体系统**：玩家/怪物/NPC/物品/宝箱基类；帧动画（按 JSON row/length/帧宽高，左向翻转）；SPAWN/DESPAWN/MOVE/TELEPORT/EQUIP/DROP/DESTROY/BLINK/LIST 同步；护甲外观 + 武器覆盖层；头顶名称标签；位置插值。
- **基础交互**：WASD/方向键行走（碰撞检测 + 出站 MOVE）；本地玩家在 WELCOME 后生成；相机跟随。
- **HUD**：血条（含变色）、玩家名、世界/在线人口、聊天输入与历史。
- **音频/存档**：攻击/击杀/聊天/传送/受伤/回血/死亡音效；昵称本地存档（`user://settings.cfg`）。
- **联调结果**：对运行中的 8000 服务端完成连接 → 握手 → HELLO → WELCOME 实机验证（正确解析 id/name/坐标/hp）。

### 本轮追加完成（战斗闭环与寻路）
- **实体血量与血条**：实体维护 hp/maxHp；头顶血条按比例缩放并随血量变色；本地玩家血条由 HUD 展示；扣血/回血/死亡更新血条。
- **战斗反馈**：受击红闪（短暂红 modulate 后恢复）；攻击挥击动画后自动回到待机；攻击冷却 0.5s；攻击时面向目标；死亡播死亡动画并隐藏血条。
- **拾取/开箱/换装**：LOOT 移除地上物品；OPEN 触发宝箱脉冲反馈；LOOTMOVE 让玩家走向物品；EQUIP 正确切换护甲/武器外观。
- **A* 点击寻路**：四方向 A*（`script/world/Pathfinder.gd`），基于碰撞网格绕障；点击地面沿路径逐格行走，键盘输入可打断寻路。
- 已移除未使用的 `phantom_camera` 插件目录。

### 本轮追加完成（动态世界与战斗反馈）
- **动画瓦片帧轮换**：`MapManager` 登记动画瓦格子（起始 id / 帧数 / 帧间隔），按各自 delay 循环切换连续 tile id，地面/高瓦层分别更新。
- **伤害/治疗飘字**：实体受击头顶飘红字 `-N`、治疗飘绿字 `+N`，上浮 0.7s 后淡出回收。
- **门传送**：踩上门格按目的地坐标/朝向本地传送并出站 TELEPORT；传送后在目的地重新判定检查点与音乐区。
- **检查点**：进入新检查点区域时出站 CHECK（去重，不重复上报）。
- **音乐区**：解析 15 个 musicAreas，跨区切换时调用 `AudioManager.play_music(id)`；BGM 文件约定 `audio/music_<id>.ogg`，当前未迁移背景音乐资源，缺文件时静默停止。

### 本轮追加完成（HUD 补齐）
- **聊天昵称解析**：`GameManager` 维护 id→名称注册表，实体生成/销毁时同步；聊天消息优先显示昵称，未知 id 兜底显示数字 id。
- **装备图标栏**：HUD 左上角显示当前护甲/武器精灵缩略图；本地换装事件后刷新，并同步 `GameManager` 装备状态。
- **断线/超时弹窗**：游戏内监听 `disconnected` 与新增的 `timeout` 信号，弹出半透明遮罩提示与「返回登录」按钮，点击回到登录场景。

### 本轮追加完成（战斗特效）
- **死亡表现**：怪物（老鼠除外）死亡切换到通用 `death` 精灵表并播死亡动画，隐藏武器与血条；尸体保留到服务端 DESPAWN/DESTROY 再移除。
- **命中火花**：新增一次性特效精灵 `EffectSprite`（播完自动回收）；攻击命中与受击时在目标身上播放 `sparks` 火花动画。
- **选中标记**：点选目标后在脚下显示 `target` 标记精灵，取消选中隐藏。

### 本轮追加完成（地图第二叠层）
- **双元素数组瓦片**：解析时拆分底层/覆盖层；新增覆盖层 `TileMapLayer`，按地面 / 覆盖 / 高瓦三层绘制；第二层中的高瓦与动画瓦同样正确归类，动画瓦记录所属层并随帧轮换。
- 实测分层：地面 43098、覆盖 16948、高瓦 12480，覆盖层数量与地图数据统计吻合。

### 本轮追加完成（断线重连与状态恢复）
- **自动重连**：进入游戏后断线，网络层按 2s 退避自动重连，最多 5 次；重连成功后自动重发 HELLO 完成握手。
- **重握手收敛**：HELLO 发送统一由 NetworkManager 在握手就绪时触发，首次登录与断线重连共用同一套凭据（昵称/护甲/武器）。
- **状态恢复**：再次收到 WELCOME 时清空旧实体、重建本地玩家，其余实体由服务端 SPAWN/LIST 补回。
- **状态提示**：弹窗区分“重连中（第 n/5 次）/重连失败/已恢复”，重连成功自动隐藏。
- **消息兜底**：入站动作增加类型与空数组保护，畸形包不再中断解析；未知消息仍走告警兜底。

### 本轮追加完成（性能：视野裁剪与特效池）
- **实体视野裁剪**：按相机视口（含 64px 边距）每 0.25s 刷新一次可见性，屏外实体隐藏并跳过帧动画；物品闪烁标志与裁剪标志分离，互不覆盖。
- **特效对象池**：火花等短暂特效走 `EffectSprite` 复用池（单类上限 16，播完回池），父实体销毁时自动从池剔除，避免悬空引用。

### 仍待完成（按优先级）
1. **战斗表现收尾**：无敌（火狐护甲）临时状态与闪烁；攻击连线/攻击抬手对齐原版；怪物尸体停留/消失时机按服务端消息再校准。
2. **地图/实体性能收尾**：动画瓦大批量格子按帧间隔分组、按需刷新；实体主对象池（按 kind 复用节点）。
3. **HUD 收尾**：成就入口；血条与选中标记样式打磨。
4. **打磨与发布**：音量/控制设置持久化；迁移并接入 BGM 区域播放；导出配置预留。

---

## 1. 现状盘点

### 1.1 已经具备的部分

| 模块 | 现状 | 评价 |
| --- | --- | --- |
| 工程骨架 | Godot 4.7 工程，主场景 `scene/login.tscn`，视口 1920×1080 | 可用 |
| 登录界面 | 标题背景图、昵称输入框、开始按钮、星尘粒子；按钮信号已接到 `login.gd` | 界面在，但登录逻辑是空桩 |
| 网络插件 | `addons/godot-socketio` 已集成；`networkManager.tscn` 内 SocketIO 节点的 `event_received / socket_connected / socket_disconnected` 信号已在场景里接线 | 插件可用 |
| 协议枚举 | `networkManager.gd` 定义了 27 个消息类型；`gameManager.gd` 定义了实体类型与 kinds 映射 | 常量已齐，但未参与运行 |
| 网络收发 | 可连 `http://localhost:8000`；收到字符串 `go` 后可发 HELLO；入站消息只打印类型名，**未做解析与分发** | 仅握手雏形 |
| 图片资源 | `img/3/` 下角色/怪物/NPC/武器/护甲/物品 PNG 已拷入 `sprite/`，tilesheet、barsheet 已在，`.import` 已生成 | 图在，缺动画元数据 |
| 字体/主题 | 阿里巴巴普惠体 Bold、`theme/new_theme.tres` | 可用 |

### 1.2 明确缺失的部分（对照原始 JS 客户端）

#### A. 网络与协议层
- 入站消息无解析：WELCOME / SPAWN / DESPAWN / MOVE / LOOTMOVE / AGGRO / ATTACK / HIT / HURT / HEALTH / CHAT / LOOT / EQUIP / DROP / TELEPORT / DAMAGE / POPULATION / KILL / LIST / WHO / ZONE / DESTROY / HP / BLINK / OPEN / CHECK 全部未处理。
- 批量消息（`data[0]` 为数组）未拆分。
- 出站封装缺失：MOVE、LOOTMOVE、AGGRO、ATTACK、HIT、HURT、CHAT、LOOT、TELEPORT、WHO、ZONE、OPEN、CHECK。
- 断线、超时、重连状态机缺失。

#### B. 数据与资源
- 缺地图数据 `world_client.json`（172×314，含 data / collisions / blocking / plateau / high / animated / doors / checkpoints / musicAreas）。
- 缺精灵动画元数据 `client/sprites/*.json`（每帧宽高、动画名→行号/帧数）。
- 缺音频资源 `client/audio/sounds/*.ogg`。
- 实体类型 ↔ 精灵文件名、武器/护甲排名、可拾取/治疗/消耗品判定等规则未移植。

#### C. 场景与世界
- 无游戏主场景：缺世界层、实体层、前景层、UI 层、跟随相机。
- 登录 → 游戏场景切换未接通；`main.tscn` 是空桩。
- 地图瓦片渲染、碰撞网格、高原/高瓦/动画瓦、门与检查点、视野裁剪均无。

#### D. 实体系统
- 无 Entity / Player / Mob / Npc / Item / Chest 类与状态机（idle / walk / atk / hurt / death）。
- 无帧动画播放（按 JSON 的 row、length、frame 宽高取 `region_rect`，左右朝向翻转）。
- 无阴影、受伤红闪、装备外观（护甲+武器）切换、命名标签、聊天气泡。
- 服务端同步：生成、消失、移动、传送、换装、掉落、销毁、闪烁全部未接。

#### E. 输入与战斗
- 无键盘（WASD/方向键）与鼠标点击移动、A* 寻路。
- 无目标选中、攻击、拾取、开箱、聊天发送。
- 无血量/伤害/受伤/击杀/治疗/无敌闪烁/攻击冷却逻辑。

#### F. HUD 与表现
- 无血条、昵称、装备栏、聊天框、世界/在线人口、目标高亮框、成就入口、断线提示。
- 无音效、命中/拾取/死亡/开箱/治疗/传送反馈、粒子特效。

#### G. 持久化与打磨
- 昵称/外观本地存档、音量与控制设置、断线重连、性能优化（视野裁剪、对象池）均未做。

### 1.3 量化估计

| 大块 | 完成度 |
| --- | --- |
| 工程与登录壳 | 60% |
| 网络协议层 | 15%（仅枚举 + 连接雏形） |
| 地图渲染 | 0% |
| 实体与动画 | 0% |
| 输入/战斗 | 0% |
| HUD/音频/特效 | 0% |
| **整体（对照可玩 MVP）** | **约 7%** |

---

## 2. 协议基线（移植必须严格对齐）

### 2.1 握手流程
1. 客户端 Socket.IO 连接 `http://127.0.0.1:8000`，命名空间 `/`，事件名 `message`。
2. 服务端就绪后下发字符串 `"go"`（超时为 `"timeout"`）。
3. 客户端发送 HELLO：`[0, 玩家名, 护甲kind, 武器kind]`。
4. 服务端回 WELCOME：`[1, id, name, x, y, hp]`。

### 2.2 服务端 → 客户端消息格式（已核对 `client/js/gameclient.js`）

| 类型 | 名称 | 载荷 |
| --- | --- | --- |
| 1 | WELCOME | `[id, name, x, y, hp]` |
| 2 | SPAWN | 玩家 `[id, kind, x, y, name, orientation, armor, weapon, target?]`；怪物 `[id, kind, x, y, orientation, target?]`；物品/宝箱 `[id, kind, x, y]` |
| 3 | DESPAWN | `[id]` |
| 4 | MOVE | `[id, x, y]` |
| 5 | LOOTMOVE | `[id, itemId]` |
| 6 | AGGRO | `[mobId]` |
| 7 | ATTACK | `[attackerId, targetId]` |
| 8 | HIT | `[mobId]`（客户端上报用，入站少见） |
| 9 | HURT | `[mobId]` |
| 10 | HEALTH | `[points, isRegen?]` |
| 11 | CHAT | `[playerId, text]` |
| 12 | LOOT | `[itemId]` |
| 13 | EQUIP | `[playerId, itemKind]` |
| 14 | DROP | `[mobId, itemId, itemKind, playersInvolved[]]` |
| 15 | TELEPORT | `[id, x, y]` |
| 16 | DAMAGE | `[id, dmg]` |
| 17 | POPULATION | `[worldPlayers, totalPlayers]` |
| 18 | KILL | `[mobKind]` |
| 19 | LIST | 首元素 19，其余为实体 id 数组 |
| 20 | WHO | 客户端上报用 |
| 21 | ZONE | 客户端上报用 |
| 22 | DESTROY | `[id]` |
| 23 | HP | `[maxHp]` |
| 24 | BLINK | `[itemId]` |
| 25 | OPEN | `[chestId]` |
| 26 | CHECK | `[id]` |

> 入站若首元素仍是数组，视为批量动作，逐条解析。

### 2.3 客户端 → 服务端消息格式（已核对 `server/js/player.js`）

| 类型 | 名称 | 载荷 |
| --- | --- | --- |
| 0 | HELLO | `[name, armorKind, weaponKind]` |
| 4 | MOVE | `[x, y]` |
| 5 | LOOTMOVE | `[x, y, itemId]` |
| 6 | AGGRO | `[mobId]` |
| 7 | ATTACK | `[mobId]` |
| 8 | HIT | `[mobId]` |
| 9 | HURT | `[mobId]` |
| 11 | CHAT | `[text]` |
| 12 | LOOT | `[itemId]` |
| 15 | TELEPORT | `[x, y]` |
| 20 | WHO | `[20, ...ids]` |
| 21 | ZONE | `[21]` |
| 25 | OPEN | `[chestId]` |
| 26 | CHECK | `[id]` |

---

## 3. 目标架构（Godot 侧模块划分）

```
godot-browser-quest/
├── autoload/
│   ├── NetworkManager.gd      # 连接、编解码、按类型发信号
│   ├── GameManager.gd          # 本地玩家状态、人口、全局标志
│   ├── Events.gd               # 全局信号总线（按需）
│   └── AudioManager.gd         # 音效播放与音量
├── script/
│   ├── data/Types.gd           # 消息/实体/方向常量 + kinds 映射 + 判定函数
│   ├── data/SpriteData.gd      # 加载 sprites/*.json，帧尺寸/动画表缓存
│   ├── net/Protocol.gd         # 入站解析、出站封装（纯静态/无节点依赖）
│   ├── world/MapManager.gd     # 地图加载、碰撞/高原网格、瓦片绘制
│   ├── world/EntityManager.gd  # 实体注册表、spawn/despawn/同步
│   ├── entities/Entity.gd      # 实体基类：位置、朝向、帧动画、标签
│   ├── entities/PlayerEntity.gd
│   ├── entities/MobEntity.gd
│   ├── entities/NpcEntity.gd
│   ├── entities/ItemEntity.gd
│   ├── entities/ChestEntity.gd
│   ├── ui/HUD.gd
│   ├── ui/ChatPanel.gd
│   ├── ui/BubbleLabel.gd
│   └── game/GameScene.gd       # 组装地图/实体/相机/输入，串联网络回调
├── data/                       # 地图 JSON、精灵 JSON（从 client 拷入）
├── audio/                      # 音效 ogg（从 client 拷入）
├── sprite/                     # 已有图片资源
└── scene/
    ├── login.tscn              # 已有，补登录逻辑
    └── game.tscn               # 新建游戏主场景
```

分层原则：网络层只负责收发与转译；世界/实体层只听信号改状态与表现；UI 层只读状态。服务端为权威，客户端不做规则裁决。

---

## 4. 分阶段完成计划（含验收标准）

### 阶段 0：工程规整与资源迁移（基础）
**任务**
- 补齐 `data/`、`audio/` 目录；从 `client/maps/world_client.json`、`client/sprites/*.json`、`client/audio/sounds/*.ogg` 拷入对应资源。
- 在 `project.godot` 注册 `GameManager / Events / AudioManager` 自动加载。
- 整理脚本目录到上述架构，保留现有可用资源。

**验收**：工程在 Godot 4.7 打开无报错；`data/`、`audio/` 资源就位；四个自动加载单例可访问。

### 阶段 1：网络协议层打通
**任务**
- 重写 `NetworkManager`：连接/断线/超时状态；`go` 握手；HELLO 封装；入站批量/单条拆分；按消息类型通过信号分发。
- `Protocol.gd`：入站字段提取为字典；出站消息数组封装。
- `GameManager`：缓存本地玩家 id/name/hp/maxHp/armor/weapon/坐标/朝向、世界与在线人口。
- 登录流程：输入昵称 → 连接 → 收 `go` → 发 HELLO → 收 WELCOME → 切到游戏场景。

**验收**：启动服务端，客户端登录后控制台可见 WELCOME 解析出的 id/name/坐标/hp；断线有日志与状态标记。

### 阶段 2：地图渲染与相机
**任务**
- `MapManager`：解析地图 JSON，生成碰撞网格、高原网格；读取地面/高瓦/动画瓦数据。
- 瓦片绘制：用 tilesheet 按帧取图，地面层先画、高瓦后画；动画瓦按帧轮换。
- 相机跟随本地玩家，限制在地图边界内；视野裁剪（只画屏幕内瓦片）。
- 门/检查点数据预留接口（阶段 5 接入传送）。

**验收**：进入场景后可见与原版一致的地块地貌；玩家移动时相机平滑跟随；不越出地图边界；画面无明显错位。

### 阶段 3：实体系统与同步
**任务**
- `Entity` 基类 + 五类实体；`SpriteData` 按 JSON 建帧动画（row/length/frame 宽高，左向翻转）。
- 接入 SPAWN（玩家/怪物/物品/宝箱分支）、DESPAWN、MOVE、TELEPORT、EQUIP、DROP、DESTROY、BLINK、LIST。
- 实体插值移动（服务端格子坐标 → 平滑过渡）；朝向与 idle/walk/atk 动画；阴影；受伤红闪；命名标签。
- 玩家外观按 armor/weapon 切换对应精灵。

**验收**：进入世界后能看到自己、其他玩家、怪物、地上物品与宝箱；移动/传送/换装/掉落/消失与服务端一致；动画方向正确。

### 阶段 4：输入、交互与战斗
**任务**
- 键盘 WASD/方向键与鼠标点击移动；客户端 A* 寻路（基于碰撞网格）。
- 点击怪物选中并攻击（ATTACK/HIT）；走近物品拾取（LOOT/LOOTMOVE）；点击宝箱 OPEN。
- 战斗状态：HEALTH/HP/DAMAGE/HURT/KILL 表现；血条更新；死亡/重生；攻击冷却；无敌闪烁（火狐护甲）。
- AGGRO 仇恨表现；聊天发送（CHAT）。

**验收**：可在地图上行走寻路；能攻击怪物、拾取装备/药水、开箱；血量随战斗变化；死亡后可重生；聊天可收发。

### 阶段 5：HUD、气泡与反馈
**任务**
- HUD：血条、昵称、当前装备（护甲/武器图标）、世界/在线人口、目标高亮框。
- 聊天面板：历史滚动、输入框、Enter 发送；头顶聊天气泡；拾取/提示浮字。
- 断线/超时提示弹窗；成就入口（先占位）。

**验收**：血条/装备/人口实时可见；聊天与气泡正常；选中目标有高亮；断线有明确提示。

### 阶段 6：音频、特效与打磨
**任务**
- `AudioManager`：命中、受伤、拾取、击杀、开箱、治疗、聊天、传送、死亡、重生、无敌等音效；音量设置。
- 命中闪光/粒子、伤害数字、掉落闪烁等反馈；动画节奏对齐原版速度。
- 性能：视野内实体裁剪、实体对象池；内存与绘制调用优化。

**验收**：关键动作有对应音效与视觉反馈；同屏多实体下帧率稳定；无明显内存泄漏。

### 阶段 7：持久化与收尾
**任务**
- 本地存档：昵称、外观、装备、成就进度；设置项（音量、控制方式）持久化。
- 断线自动重连与状态恢复；全流程回归对照原版浏览器客户端；导出配置预留。

**验收**：重启后恢复昵称/外观；设置保留；异常断线可重连；核心流程与原版体验一致。

---

## 5. 风险与对策

| 风险 | 说明 | 对策 |
| --- | --- | --- |
| 地图数据体量大（456KB JSON） | 直接整图加载可能占用内存 | 按视口裁剪绘制；必要时分区解析；先保证可显示再优化 |
| 精灵帧布局与原版不一致 | 各 PNG 帧宽高/行号来自 JSON，不能凭猜 | 严格读取 `sprites/*.json` 的 width/height/animations；先在 rat/warrior 上校准 |
| 多人同步时序 | 服务端权威，直接覆盖会跳变 | 位置用插值过渡；重要动作以服务端回包为准 |
| 无 Godot 编辑器交互环境 | 场景/脚本难以即时可视化校验 | 脚本尽量纯逻辑可无头解析；场景节点用代码搭建为主；关键节点结构保留可读 `.tscn` |
| 协议边角消息遗漏 | CHECK/ZONE/WHO 等次要消息 | 先打通 MVP 必需消息，边角消息在阶段 4/5 补齐并留日志兜底 |

---

## 6. 当前执行顺序（最近三步）

1. 阶段 0：资源拷入 + 自动加载注册 + 目录规整。
2. 阶段 1：网络协议层 + 握手登录链路跑通（对照运行中的 8000 服务端联调）。
3. 阶段 2：地图加载渲染 + 跟随相机，先把“人站在地图上”跑起来。

后续阶段按第 4 节顺序推进，每个阶段独立验收后再进入下一阶段。

---

## 7. 战斗收尾 + 性能/打磨批次（2026-12-04）

### 本轮已落地
- **无敌/火狐状态**：拾取火焰药水（FIREPOTION）进入 15 秒无敌，外观切 `firefox` 精灵，计时结束恢复原护甲；拾取播放 `firefox` 音效。`Entity.start_invincible/stop_invincible`，由 `EntityManager._on_loot` 在移除实体前判定 kind 触发。
- **受击目标标记**：ATTACK 消息中被攻击方短暂头顶 `target` 标记 0.6 秒（已被本地选中则不覆盖），对应原版被攻击者的目标指示；攻击者播攻击动作、受击者播命中火花。
- **动画瓦分组刷新**：`MapManager` 动画瓦按帧间隔（delay）分组共享节拍时钟，不再每格独立累计计时器；组内到期才逐格推进帧并 `set_cell`，减少每帧字典取值与浮点转换开销。
- **音频设置持久化**：`AudioManager` 启动从 `user://settings.cfg` 读回 `enabled/volume_db`；`set_enabled/set_volume` 变更后写回。昵称存档仍由 `login.gd` 写入同一配置文件。
- **成就核心**：`Achievements` 定义表 + `AchievementTracker` 自动加载；击杀/承伤/换装/火狐/区域/坐标/NPC/Boss/掉落归属/脱战/复活多类成就自动判定，解锁持久化、播音效、HUD 顶部提示与列表面板。
- **实体主对象池**：`EntityManager` 按 category 复用节点（每类上限 8），回收前清理状态/补间/子节点，`setup` 重建前二次清理残留；`clear_all` 连同池释放。

### 已校验
- Godot 4.7.2 无头 `--import` + `game.tscn` / `login.tscn` 启动，无 SCRIPT ERROR / Parse Error。

### 待办（后续阶段）
- **成就系统（部分落地）**：已新增 `script/data/Achievements.gd`（20 项定义，对照 `client/js/game.js` 218–337 行）与自动加载 `autoload/achievementTracker.gd`。
  已接入触发：
  - 阈值统计：ANGRY_RATS / SKULL_COLLECTOR / HUNTER / MEATSHIELD / STILL_ALIVE（复活计数走重生按钮）。
  - 拾取/换装：A_TRUE_WARRIOR（武器）、FAT_LOOT（护甲）、FOXY（火狐药水）、FOR_SCIENCE（拾取 CAKE 传送门蛋糕，原版非传送门触发）。
  - 区域/坐标：INTO_THE_WILD（forest）、UNDERGROUND（cave）、AT_WORLDS_END（beach）、NO_MANS_LAND（desert）、HOT_SPOT（lavaland）、TOMB_RAIDER（墓地坐标带 x≤27、y 113–123）。
  - 交互：SMALL_TALK（点击 NPC）、RICKROLLD（点击 Rick）、HERO（击杀 BOSS）。
  - 解锁 id 持久化到 `settings.cfg`，播 `achievement` 音效，HUD 顶部弹出提示条。
  - HUD 成就面板：右上角按钮显示解锁计数，展开列表展示已解锁（金色名称+描述）、未解锁普通（灰名）、未解锁隐藏（???）；解锁后自动刷新。
  - 掉落归属与脱战：DROP 物品保留 `was_dropped/involved`，拾取时本地玩家未参战解锁 NINJA_LOOT；ATTACK 记录攻击者，本地玩家 TELEPORT 脱战解锁 COWARD。
  - 死亡/重生：本地玩家阵亡弹出死亡遮罩与「重生」按钮；按钮在现有连接上重发 HELLO（服务端对 isDead 玩家放行二次握手），WELCOME 回来后清场重建；点击重生累加复活计数，接入 STILL_ALIVE 判定。**真实重生/复活表现待起服务端实测**。
  仍待接入：成就计数项当前为会话级（原版存本地持久化）。

### 真实服务端联调结论（2026-12-04，Node v22 + socket.io 4.8.3 / EIO4，127.0.0.1:8000）
无头探针直连运行中的 `node server/js/main.js` 实测通过：
- **握手**：连接 → 服务端发 `"go"` → 客户端 HELLO `[0,name,armor,weapon]` → 收到 WELCOME `[1,id,name,x,y,hp]`（实测 id=553、hp=80），人口 POPULATION 正常。
- **实体拉取（已修复）**：服务端先发 LIST(19, 可见实体 id 列表)，客户端必须回 WHO(20, id 列表)，服务端才逐条推 SPAWN(2)。原代码只解析 LIST 未回 WHO，导致场景内无实体；已在 `EntityManager._on_entity_list` 对未知 id 调用 `NetworkManager.send_who(unknown)`，对齐原版 `sendWho(newIds)`。修复后实测收到 21–25 个 SPAWN（物品/鼠怪/NPC），类别、坐标、朝向、target 下标与服务端 `getState()` 一致。
- **出站动作（均已实测被服务端接受）**：CHAT(11) 回环正常（广播 `[11,id,text]`）；MOVE(4) 更新位置；ATTACK(7) 接战广播目标；HIT(8) 真正对怪造成伤害（实测回推 `[16,1220,7]`）；HURT(9) 上报承伤（实测玩家 80→73，随后回复回满）；AGGRO(6) 就近引怪成功；LOOTMOVE(5) 远处拾取走位被接受；ZONE(21) 换区刷新被接受；WHO(20) 实体查询闭环。
- **协议核对**：消息编号 0–26 与 `shared/js/gametypes.js` 一致；SPAWN 字段布局——物品/宝箱 `[2,id,kind,x,y]`，怪物/NPC `[2,id,kind,x,y,orientation,target?]`，玩家 `[2,id,kind,x,y,name,orientation,armor,weapon,target?]`，客户端解析下标全部吻合。
- **排除项**：服务端日志每条 `Received` 打印两遍，是 `ws.js` 与 `player.js` 两处各记一条日志，并非客户端重发；HELLO 未重复发送。
- **出站覆盖**：原版 14 类出站消息已全部接通——HELLO/MOVE/LOOTMOVE/AGGRO/ATTACK/HIT/HURT/CHAT/LOOT/TELEPORT/WHO/ZONE/OPEN/CHECK。
  - LOOTMOVE：点击远处物品先寻路走过去并广播走位，到达后再发 LOOT。
  - AGGRO：每 1 秒扫描身边主动怪（鼠/蝙蝠非主动；Boss/死亡骑士仇恨范围 3 格，其余 1 格），进入范围且尚未仇恨本地玩家时上报；已上报去重，目标脱离后重置。
  - ZONE：过门传送后补发，服务端重算分组并销毁/推送新可见实体。
  - HIT/HURT：接战发一次 ATTACK，每挥发 HIT 造成伤害；身边正攻击本地玩家的怪物相邻时按周期上报 HURT（无敌/火狐期间不上报）。
- **尚未在真实环境实测**：走远门 TELEPORT(15) 后新分区 LIST/WHO 刷新、开箱 OPEN(25)、拾取 LOOT(12) 落地与换装、断线拔网/重启服务端的重连、死亡后二次 HELLO 重生；这些链路代码已接，仅无头编译通过，需编辑器/真人操作复验。

- **实体主对象池**：`EntityManager` 按 category 缓存回收节点（每类上限 8），生成优先复用；`Entity.prepare_for_recycle` 清理状态/补间/子节点，`setup` 重建前二次清理残留子节点；`clear_all` 连同池一并释放。
  | id | 键名 | 名称 | 条件 |
  | --- | --- | --- | --- |
  | 1 | A_TRUE_WARRIOR | A True Warrior | 找到新武器 |
  | 2 | INTO_THE_WILD | Into the Wild | 走出村庄 |
  | 3 | ANGRY_RATS | Angry Rats | 击杀 10 只鼠（统计） |
  | 4 | SMALL_TALK | Small Talk | 与 NPC 对话 |
  | 5 | FAT_LOOT | Fat Loot | 拿到新护甲套装 |
  | 6 | UNDERGROUND | Underground | 探索至少一处洞穴 |
  | 7 | AT_WORLDS_END | At World's End | 到达南岸 |
  | 8 | COWARD | Coward | 成功摆脱敌人 |
  | 9 | TOMB_RAIDER | Tomb Raider | 找到墓地 |
  | 10 | SKULL_COLLECTOR | Skull Collector | 击杀 10 具骷髅（统计） |
  | 11 | NINJA_LOOT | Ninja Loot | 拿到未亲手战斗所得物品 |
  | 12 | NO_MANS_LAND | No Man's Land | 穿越沙漠 |
  | 13 | HUNTER | Hunter | 击杀 50 个敌人（统计） |
  | 14 | STILL_ALIVE | Still Alive | 复活 5 次（统计） |
  | 15 | MEATSHIELD | Meatshield | 承受 5000 点伤害（统计） |
  | 16 | HOT_SPOT | Hot Spot | 进入火山区域 |
  | 17 | HERO | Hero | 击败最终 Boss |
  | 18 | FOXY | Foxy（隐藏） | 找到 Firefox 服装 |
  | 19 | FOR_SCIENCE | For Science（隐藏） | 进入传送门 |
  | 20 | RICKROLLD | Rickroll'd（隐藏） | 跟 NPC 唱歌 |
- **BGM 资源**：原版包内未随附背景音乐（受版权限制）；`AudioManager.play_music(id)` 在缺 `audio/music_<id>.ogg` 时已静默停止，待外部素材就位后按 `forest/village/cave/beach/lavaland/boss/desert` 放入即可。
- **其他打磨**：血条/选中标记样式细化；导出配置预留；断线重连需在真实拔网/重启服务端下人工实测。

---

## 8. 表现缺口批次：阴影 / 气泡 / 高原排序（2026-12-04）

### 本轮已落地
- **实体脚下阴影**：角色（玩家/怪/NPC）与物品脚下挂 `shadow16` 精灵（半透明黑、偏移 y+8、z_index=-1 压在身体之下）；宝箱无阴影（对照原版 `item.js` hasShadow=true、`entity.js` 默认 false、`chest.js` 不覆写）。实体回收时随子节点释放。
- **NPC 台词气泡**：新增 `script/data/NpcDialogue.gd`，按精灵名收录原版 `npc.js` NpcTalk 全部 16 类 NPC 台词；点击 NPC 时 `Entity.talk_line()` 按 `talkIndex` 循环取下一条并弹出气泡，未收录返回空串。
- **聊天气泡**：`Events.chat(player_id, text)` 由 `EntityManager._on_chat` 按实体 id 定位并调 `show_bubble()`；气泡白底圆角面板，5 秒生命周期（`BUBBLE_LIFETIME`），重复触发重置计时并更新文本，自动剥离 HTML 标签；本地玩家与其他玩家均可头顶显示。
- **高原遮挡与深度排序**：`EntityManager` 注入 `MapManager` 引用；实体生成/移动/走位/传送后调 `apply_sort(on_plateau)`，`z_index = grid_y*2 + (高原格 1)`，屏幕下方实体后画压前，高原格层级偏移。

### 已校验
- Godot 4.7.2 无头 `--import` + `game.tscn` / `login.tscn` 启动，无 SCRIPT ERROR / Parse Error。

### 待办
- 气泡/阴影/排序尚未在真实运行场景人工目检（气泡宽度与落点、阴影偏移、高原遮挡观感需编辑器对照原版微调）。
- 其余遗留同第 7 节：成就计数项会话级、BGM 素材缺、控制设置界面、导出配置；换区刷新/开箱/拾取换装/拔网重连/死亡二次握手重生待真人复验。

---

## 9. 开箱 / 拾取换装落地链路补完（2026-12-04）

### 服务端协议核对结论
- **OPEN(25) 为纯出站**：服务端 `message.js` 无 Open 消息类；点宝箱后服务端 `handleOpenedChest` 直接广播宝箱 DESPAWN(3)，再在原地 SPAWN(2) 掉落物品，不回推 OPEN。原版客户端是在**收到宝箱 DESPAWN 时**本地播开箱死亡动画再移除。
- **LOOT(12) 为纯出站**：拾取后服务端 `broadcast(item.despawn())` 广播物品 DESPAWN，物品靠 DESPAWN 移除；客户端不收 inbound LOOT。
- **EQUIP(13)**：换装后广播 `[13, playerId, itemKind]`；护甲换身体精灵、武器换手持精灵。
- **DROP(14)**：`[14, mobId, itemId, kind, involved]`，掉落物在死怪位置生成。

### 本轮已落地
- **宝箱走近再开箱**：点击远处宝箱先寻路走位，到达相邻格再发 OPEN 并播 `chest` 音效；相邻则直接开箱。键盘手动移动会清掉待开箱目标。
- **开箱动画落地**：宝箱收到 DESPAWN 时本地切 `death` 精灵播死亡动画、隐藏脚下阴影，0.6 秒后延迟回收；其余实体仍即时移除。
- **换装图标刷新**：补上 HUD 对 `Events.equip` 的订阅（此前漏接，换装后左上角护甲/武器图标不刷新）；实体身体/手持精灵与 `GameManager.armor/weapon` 同步更新。
- **拾取音效**：相邻拾取与走到物品旁拾取均播放 `loot` 音效。

### 已校验
- Godot 4.7.2 无头 `--import` + `game.tscn` / `login.tscn` 启动，无 SCRIPT ERROR / Parse Error。

### 待真人复验
- 真实服务端下：点宝箱→走位→开箱动画→物品落地；拾取护甲/武器后身体外观与 HUD 图标同时更新；药水/汉堡回血飘字；怪物掉落物归属与 Ninja Loot 判定。

---

## 10. 真实服务端联调补充：广播排除自己 + 本地乐观拾取（2026-12-04）

### 关键协议发现（`server/js/player.js` + `worldserver.js` 实证）
- `Player.broadcast(message, ignoreSelf=true)` **默认排除发送者本人**；`worldserver` 回调里 `pushToAdjacentGroups(group, message, ignoreSelf ? player.id : null)` 会把本地玩家 id 跳过。
- 因此**拾取者本人收不到自己那次动作产生的 DESPAWN(3) / EQUIP(13) / MOVE(4) / LOOTMOVE(5) / ATTACK(7) 广播**；这些消息只发给周围其他玩家。服务端日志实证：LOOT 后服务端 `Removed <item>` 并 `probe equips <kind>`，但本地连接不会收到对应 DESPAWN/EQUIP 回包。
- 回血药水/汉堡走 `server.pushToPlayer(self, health())`（点对点，含自己），所以本地血量由 HEALTH(10/23) 入站刷新；换装与物品移除不能等广播，必须**本地乐观更新**。

### 本轮已落地（修正上述缺口）
- **本地乐观拾取**：`EntityManager.local_loot(item_id)` 抽出共享 `_apply_loot`——本地移除物品实体；护甲/武器立即切本地玩家身体/手持精灵、写回 `GameManager.armor/weapon` 并 `Events.equip.emit` 刷新 HUD；火狐药水/蛋糕/掉落归属成就照旧判定。
- **两条拾取入口都接乐观落地**：`GameScene` 相邻直拾、走位到达拾取，在 `send_loot` 后立即调 `entities.local_loot(item.id)`，不再依赖不会到达本地的 DESPAWN/EQUIP。
- **清理临时调试残留**：移除 `networkManager.gd` 的 `[NET-RAW]` / `[NET-DEBUG]` 入站打印；删除联调探针 `_probe.gd` / `_probe.tscn`。
- **修重复连接**：HUD `_ready` 原本两次 `Events.equip.connect(_on_equipment_changed)`，去掉重复一条。

### 已校验
- Godot 4.7.2 无头 `--import` + `game.tscn` / `login.tscn` 启动，无 SCRIPT ERROR / Parse Error / 重复信号连接告警。
- 真实服务端（127.0.0.1:8000）握手：WELCOME(id/name/x/y/hp) → LIST → 回 WHO → SPAWN 批量三层嵌套解包正常；LOOT 出站被服务端接受并完成物品移除/武器换装。

### 待真人复验（无头看不出画面）
- 本地拾取后物品就地消失、护甲/武器外观与左上角 HUD 图标同时刷新；其他在线玩家能看到本玩家换装（依赖入站 EQUIP 广播）。
- 开箱完整画面链：走近宝箱→OPEN→宝箱死亡动画→原地掉落物 SPAWN。
- 换区 LIST/WHO 刷新、药水/汉堡回血飘字、掉落归属与 Ninja Loot、断线拔网/重启服务端重连、死亡二次 HELLO 重生。




---

## 11. 登录后 HUD 正常但地图/实体空白：渲染链路定位与修复（2026-12-05）

### 现象
- 联机握手成功（HUD 血条 80/80、成就、人口、聊天框都在），但主视口整片灰色，地图瓦片与实体不可见。

### 根因 1：图集瓦片未显式注册（整片地图空白）
- Godot 4 的 `TileSetAtlasSource` 必须对图集坐标显式 `create_tile(Vector2i(cx,cy))`，否则 `set_cell` 写入的格子 `has_tile=false`、不渲染。
- 修复：构建图集后按整列×整行全量 `atlas.create_tile(...)`。

### 根因 2：本地玩家在场景订阅 welcome 之前已生成（本地角色缺失）
- `Events.welcome` 在登录场景阶段就触发并写入 `GameManager.player_id/grid_x/grid_y/name/hp`；`GameScene` 切场景后才 `_ready` 订阅，错过这次 welcome，本地玩家实体从未创建（怪物/NPC/物品是进场景后才 SPAWN，所以正常）。
- 修复：抽出 `_setup_local_player(...)`；`GameScene._ready` 末尾若 `GameManager.player_id != -1`，依据已有状态直接补建本地玩家；welcome 信号保留给断线重连。

### 根因 3：TileSet.tile_size 与图集区域尺寸不匹配（瓦片已写入但不绘制）
- 迁入 `sprite/tilesheet.png` 即原版 `img/3/tilesheet.png`（960×4704），是 `img/1`（320×1568，16px/格，20×98）的 **3 倍最近邻放大**：源瓦片 48px、20 列×98 行（Python 逐块比对 1960/1960 与 img/1 一致；16px 步长仅 78/1960）。
- 关键坑：只设了 `atlas.texture_region_size=48`，但 `TileSet.tile_size` 仍默认 16，两者不匹配导致瓦片不显示。
- 修复：`tile_set.tile_size = Vector2i(src_tile, src_tile)`；图集区域、列数（宽/48=20）、世界像素格子（grid×48）、Entity/GameScene 的 TILE 全部对齐 48。
- 注意：瓦片编号到图集坐标就是 `col=id%20, row=id/20`；原版 `drawTile` 里的 `tileid+1` 被 `getX` 的 `-1` 抵消，无额外偏移。

### 本轮落地文件
- `script/world/MapManager.gd`：图集全量注册；48px 源瓦片/20 列/世界 48 格；`tile_size=48`。
- `script/game/GameScene.gd`：`_setup_local_player` 抽取 + `_ready` 按 GameManager 状态补建本地玩家；`TILE=48`。
- `script/entities/Entity.gd`：`TILE=48`。

### 待复测/残留
- 窗口化复测：地面/水/石径/房屋/树木已正常（win9）；仍有少量边缘/高瓦（斜向箭头片、深色条带）需对照原版核对归属层与锚点。
- 收尾清理：`EntityManager._create_entity` 末尾 `[ENT]` 调试 print；`login.gd` 自动连入定时器与默认名填充需还原。
- 实体帧尺寸随精灵不等（14~72），大帧(boss/ogre/rat 48)与小帧(item-* 16)的居中/锚点可能要按 `sprites/<id>.json` 的 `offset_x/offset_y` 微调。

### 补充更正（同轮复测后）：瓦片错位的真正主因是 gid 偏移，不是步长
- 离线三栏对比（编号 0 / +1 / -1）证实：地图 `data` 存的是 **1-based Tiled gid**，图集 0 基槽位必须是 `gid - 1`；`gid=0` 表示空单元格（跳过，不画）。直接用 `id` 当槽位会整体错开一格，表现为竖条纹、火焰/箭头/杂物混入地面。
- 修复：`_atlas(id)` 改为 `slot=id-1`（`id<=0` 返回空槽 `-1,-1`）；`high` / `animated` 查表同步由 `id+1` 改为直接 `id`（数组存的就是 gid）。
- 步长结论维持：img/3 为 3 倍图集，源瓦片 48px、20 列×98 行；另需显式设置 `TileSet.tile_size=48`，否则即便 `atlas.texture_region_size=48` 瓦片也不绘制。
- 复测（win10）：草地/沙径/大树/岩石/房屋石径边缘连贯，条纹与斜箭头消失；离线合成全图分区正确（熔岩/沙漠/森林村庄/海滩）。

## 12. 实体精灵不可见：精灵 PNG 同为 3 倍源图，切片需 ×3（2026-12-05）

### 现象
- 地图正常后，本地玩家/怪物/NPC 只剩名字标签和血条，身体精灵不可见（仅极小碎片）。

### 根因
- 全部 69 个精灵 PNG 与地图图集一样是 **3 倍源图**：源帧像素 = JSON 逻辑宽高 ×3（扫描校验：如 clotharmor JSON 32×32、PNG 480×864 = 5 列×9 行 ×96px 源帧）。
- `SpriteData.get_frame_rect` 原先按 1x 逻辑宽高切源图，只截到角色左上角 1/3 区域，近乎透明，导致身体不可见。

### 修复
- `SpriteData` 增加 `RENDER_SCALE=3`；`get_frame_rect` 的帧边长/步距均 ×3（`w=json.width*3, h=json.height*3`，`Rect2(i*w, row*h, w, h)`）。
- 清掉 `EntityManager._create_entity` 末尾残留的 `[ENT]` 调试打印。

### 复测（win12）
- 本地玩家（持剑金发英雄）、绿甲角色、怪物身体均正常显示，尺寸与 48px 格子协调。
- 待办：实体锚点/偏移仍按精灵 JSON `offset_x/offset_y` 微调（名字与身体的相对位置、脚底对齐）。

## 13. 地图房屋/石径缺块：数组多元素被截断（2026-12-05）

### 现象
精灵修复后，离线 ground+overlay 三遍合成的村庄完全连贯，但实机房屋/屋檐/石径边缘仍有矩形缺块、沙方块透出草地、屋顶被相邻草块压住。

### 根因
- `world_client.json` 的 `data` 单元格数组**不止 2 个元素**：长度分布 1→35313、2→14884、3→3474、4→308、5→27；共 **3809 格含第 3 个及以上元素**。
- 旧 `MapManager._load_map` 只取 `v[0]`（地面）与 `v[1]`（覆盖层），**第 3、4、5 个元素被直接丢弃**。这些元素正是屋檐/山墙/石径垫/草边等覆盖瓦，丢失后露出底下的草地/沙地，表现为缺块与沙方块。
- 原版 `game.js.forEachVisibleTile` 用 `_.each(m.data[tileIndex], callback)` **遍历数组全部元素**逐个 `callback(id-1, tileIndex)` 绘制，不存在只取前两个的限制。
- 另：原版 renderer 绘制顺序为 背景(ground+overlay) → 动画瓦 → 实体 → **高瓦前景（压实体之上）**；我方高瓦层原先在实体之下。

### 修复（`script/world/MapManager.gd`）
- 数据模型改为 `_cells: Array`，每格保存全部 gid（顺序与数据一致）；`_data` 仅保留首元素供 `tile_id_at`/碰撞读取。
- `_build_tile_layers` 逐格遍历 `_cells[idx]` 全部元素，按下标 `j>0` 判覆盖层，再交 `_classify_tile` 分 high/animated/overlay/ground。
- `_high_layer.z_index = 1000`（高于实体 `grid_y*2 ≤ 626`），对齐原版高瓦在实体之后绘制。
- 口径复核（与原版逐行一致）：图集槽位 `gid-1`；列 `(gid-1)%20`、行 `floor((gid-1)/20)`；high/animated 表按 gid 查；max gid 1921，槽位 1920 在图集 20×98 范围内，无越界。

### 复测（win15）
- 蓝顶房子屋顶/烟囱/阁楼窗/木框架/门廊/双窗/门前石垫完整，树木/岩石/栅栏/老鼠/沙草边界自然连贯，与离线 `village_offline.png` 同区域一致；win14 左红顶房、石径垫不再被草覆盖。
- 待真人绕图扫一遍其余分区（熔岩/沙漠/海滩/洞穴）确认无个别边缘瓦；实体锚点偏移（`offset_x/offset_y`）仍未调。

## 14. 底部操作栏 HUD 独立化（2026-12-05）

### 结构拆分
- `scene/hud.tscn`：根 Control（全屏锚定、鼠标忽略）挂 `script/ui/HUD.gd`，即底部操作栏本体。
- `scene/hud_test.tscn`：测试场景，绿色占位背景 + 实例化 `hud.tscn`，可脱离游戏主场景单独打开调试：
  `Godot --path <proj> res://scene/hud_test.tscn`。
- `GameScene.gd` 改为 `load("res://scene/hud.tscn").instantiate()` 挂载 HUD，不再 `HUD.new()`。

### 关键排查结论
- 底栏控件在引擎渲染目标内完整绘制（血条框+红心/绿色填充/HP 数字/护甲槽/武器槽/中央昵称/人数/聊天·成就·帮助·静音四按钮/聊天历史与输入框）；早先在实机窗口截图里“看不到”，是**窗口尺寸/拉伸裁剪**叠加系统截图（PrintWindow）抓不到窗口底部一条所致，并非 HUD 未建。
- 曾把 `window/stretch/mode` 误写成 `keep`（`keep` 是 aspect 取值不是 mode）；非法 mode 回退成裁剪。现配置：`mode="canvas_items"`、`aspect="expand"`，内部视口 1280×720，2D 控件按真实窗口缩放。
- 装备槽精灵原先整表铺开（多帧并排）：根因是图标 Sprite2D 未开 `region_enabled`，`region_rect` 被忽略；已在 `_set_icon` 开启区域裁剪并缩放到 0.83。

### 遗留
- ~~装备槽图标复用实体 idle_down 帧~~（已解决，见第 15 节）。
- 底部按钮 45px 高在 720 视口下缘略压边，后续可调按钮高度/上移 2px。
- 地图沙/草、水/草交界个别直角边缘缺口仍待逐区复核（见第 13 节遗留）。

## 15. 同格多元素分层修复 + 独立地图测试场景（2026-12-05）

### 根因（缺口主因）
- Godot `TileMapLayer` **每格每层只能存一张瓦**；原版一个格子可叠 2~5 个 gid。旧实现只有 ground/overlay/high 三层，同一格内 j>0 的第二、第三张覆盖瓦在同一 overlay 层里被后写的 `set_cell` 覆盖，导致草边/草细节/水缘过渡瓦丢失，露出底下沙地底，形成直角方块缺口。
- 实测对账：修复前 overlay 层每格只保留最后一张；格子 (48,215) 数据 `35 | 199 | 78`，199 被 78 顶掉。

### 修复（`script/world/MapManager.gd`）
- 按数组下标 `j` 各建一层静态层 `_static_layers[0..n-1]`（数据最长 5），元素 j 落第 j 层，叠放顺序与原版数组顺序一致。
- 高瓦同样按下标拆成 `_high_layers[0..n-1]`，`z_index = 1000 + j`，既压在实体之上又保留同格多高瓦顺序；动画高瓦同路。
- 对账（排除空瓦 gid=0）：静态各层与 Python 离线统计吻合；high 落格 2670 = 离线 high 元素数；无整层丢瓦。

### 独立地图测试场景
- `scene/map_test.tscn` + `script/world/MapTest.gd`：不连服务器、不建实体，直接 `MapManager.new()` 加载本地 JSON。
- 操作：WASD/方向键平移，滚轮缩放，`R` 回到初始点；左上角 Label 显示当前相机格子/缩放/地图尺寸。初始点可在编辑器改 `spawn_cell`。
- 运行：`Godot --path <proj> res://scene/map_test.tscn`，便于和原版静态页逐区对照。

### 遗留
- 仍需真人绕图扫熔岩/沙漠/海滩/洞穴等分区，确认个别边缘瓦；实体锚点 `offset_x/offset_y` 未按精灵 JSON 处理。

### 装备槽物品图标（HUD.gd）
- 底栏护甲/武器槽原先复用实体 `idle_down` 帧；改为优先加载 `res://sprite/item-<类型名>.png`（与原版 `item-<spriteName>.png` 一致），取 `idle` 动画首帧、区域裁剪 48×48、缩放 0.83；图标缺失时回退实体帧。
- 13 件可装备（6 甲 + 7 武器）图标 PNG/JSON 均已就位；引擎目标图核对：左槽布衣、右槽短剑显示正确。

## 16. 目标光标与到位待机修复（2026-12-05）

### 地面目的地目标光标（GameScene.gd）
- 原先只有选中实体身上的标记，缺少原版点击寻路时在目的格显示的目标框。
- 新增独立 `_cursor`（target 精灵，`move` 4 帧循环）：点击地面/物品/宝箱寻路时在目的格显示，到达（路径清空/拾取/开箱）、改走键盘方向键或选中实体后隐藏。
- 另补鼠标悬停检测：`InputEventMouseMotion` 下拾取实体，悬停时显示其目标框，移开后清除非当前选中目标的高亮。

### 到位后停止走路动画（Entity.gd）
- 原先 `apply_move` 切到 `walk` 后没有回到 `idle`，到位后走路动画一直循环。
- 新增 `_walk_timer`：每次迈步重置为 0.12s，计时归零且仍处于 `walk` 状态时 `_play_state("idle")`；连续移动时每次迈步刷新计时，松手/到位后即停在待机动画。

## 17. 悬停光标跟随 + 实体锚点偏移与武器帧修复（2026-12-05）

### 地面光标跟随鼠标悬停（GameScene.gd）
- 诉求：鼠标在地图上移动时目标框就跟随所在格子，不再只有点击后才出现。
- `_update_hovered(pos)`：无实体悬停时按 `floor(像素/TILE)` 算格子并 `_show_cursor(cell)`；悬停到实体上则 `_hide_cursor()`，由实体身上的标记接管。
- 新增 `_cursor_cell` 记录当前光标格：`_show_cursor` 仅在格子变化时重定位并重置帧，鼠标在同一格内移动不会反复重置光标动画；`_hide_cursor` 清空该记录。
- 格子换算从 `round` 统一为 `floor`，对齐原版 `getMouseGridPosition`（取模向下取整）。
- 移除 `_physics_process` 中“路径为空就每帧隐藏光标”的逻辑（会盖掉悬停跟随）；仅在键盘改走、寻路受阻、选中实体时隐藏。

### 实体锚点偏移（Entity.gd）
- 根因：身体/武器精灵一直以格子中心居中，从未应用精灵 JSON 的 `offset_x/offset_y`，角色相对地面站位偏高/偏浮，走路帧观感错位。
- 新增 `_anchor_offset(data)`：按 `offset_x/offset_y × RENDER_SCALE`，结合精灵逻辑宽高换算到以格子中心为原点的精灵中心位置；`_refresh_body_sprite` / `_refresh_weapon_sprite` 分别给身体、武器设置锚点。
- 口径对齐原版 `renderer.drawEntity`：原版在格子左上角 + `offsetX*s, offsetY*s` 处 drawImage；玩家布衣/短剑均为 32×32、offset (-8,-12)。

### 武器帧矩形与走路节奏（Entity.gd）
- 武器原先直接复用身体帧矩形；改为用 `_weapon_data` 按自身宽高/动画行/帧裁剪，缺目标动画时回退 `idle_down`。
- 帧速常数已与原版 `character.js` 核对一致：walk 100ms、idle 450ms、atk 50ms，步间补间 120ms（moveSpeed）；未盲目放慢。
- `_walk_timer` 由 0.12s 放宽到 0.18s，避免连续寻路/按键时步与步之间闪回待机动画造成“不流畅”。

### 待真人复验
- 锚点与武器帧改动需在登录实机里走几步、转向、挥剑核对；无头编译/场景实例化均无脚本与解析错误。
- 其他怪物/NPC 的独立 walk/idle/atk 速度（mobs.js/npcs.js）尚未逐一移植，当前统一用玩家速度。

## 18. 悬停受阻格红框区分（2026-12-05）

### 原版口径（renderer.js / game.js）
- `updateCursorLogic`：`hoveringCollidingTile = map.isColliding(x,y)` 时 `targetColor = rgba(255,50,50,0.5)`，否则 `rgba(255,255,255,0.5)`；`drawTargetCell` 用 `drawCellHighlight` 在鼠标格画 2px 描边矩形（非填充）。
- target 精灵表只有 `move`/`atk` 两行动画，没有受阻专用帧；受阻与可走的区别就是描边颜色。

### 实现（GameScene.gd）
- 新增 `_hover_box`（Panel + StyleBoxFlat 透明底、2px 描边），跟随鼠标悬停地面格；`is_colliding` 为真画红框，否则白框。
- 悬停到实体、键盘改走、寻路受阻、选中实体时隐藏悬停框；点击寻路的目的地仍由独立 `_cursor` target 精灵标记。
- 诊断截图核对：草地可走格白描边正常；受阻格多落在房屋/岩石等高瓦覆盖格内，红框被墙体盖住只露边缘，属正常。

## 19. 修复点击被悬停框拦截 + 走路抽帧抖动（2026-12-05）

### 点击失效（GameScene.gd）
- 新增的悬停框 `_hover_box` 是 Panel（Control），默认 `mouse_filter=STOP`，悬停时吃掉鼠标事件，导致 `_unhandled_input` 收不到点击。
- 设为 `MOUSE_FILTER_IGNORE`，框体只做显示，不拦截鼠标。

### 走路一抖一抖（Entity.gd）
- 根因：原版 `entity.setAnimation` 在当前动画名与目标相同时直接 return，**不重置帧**（仅 atk 重置）；我方 `apply_move` 每迈一格都调 `_play_state("walk")`，把 `_frame` 重置回 0、`_frame_timer` 清零，每走一格腿法就跳回起始帧，观感抽动。
- `_play_state` 增加同名动画跳过保护：命中的候选键与当前 `_anim_key` 一致时直接返回，不复位帧与计时；仅在切换到另一动画（idle/walk/atk、或转向换后缀）时重置。

## 20. 外围 UI 补全：通知条 / tooltip / 人数弹窗 / 成就分页（2026-12-05）

### 拾取/系统通知条（Events.gd / Types.gd / EntityManager.gd / HUD.gd）
- Events 新增 `notify(message)` 信号；`Types.LOOT_MESSAGES` 按原版 items.js 映射各武器/护甲/消耗品拾取文案。
- `_apply_loot` 拾取后广播对应文案；进入世界时 HUD 收到 welcome 弹 “Welcome to BrowserQuest!”。
- 底栏中央 `_notify` 改为通知 Label：显示 5 秒后淡出，重复触发重置计时；原先这里误显示本地玩家名（头顶名标签已承担身份显示）。

### 装备槽 tooltip（HUD.gd）
- 护甲/武器槽 `mouse_entered` 在槽位上方弹出物品名（kind 名首字母大写），`mouse_exited` 隐藏；空槽不弹。tooltip 自身 `MOUSE_FILTER_IGNORE`，不挡鼠标。

### 在线人数弹窗（HUD.gd）
- 人数 Label 可点击，切换小弹窗显示 “This world / Total” 分层人数；再次点击关闭。

### 成就分页（HUD.gd）
- 对齐原版每页 4 项（20 项共 5 页）：新增上一页/下一页按钮与“已解锁/总数 · 第 x/y 页”计数；首末页禁用对应按钮。列表改为当前页切片渲染。

### 遗留
- 登录读档面板暂未展示角色头像外观（仅显示昵称）。

## 21. 击杀提示 + 通知双行轮换（2026-12-05）

### 击杀提示（Types.gd / HUD.gd）
- `Events.kill(kind)` 此前已由 NetworkManager 解析，只接给了成就统计；HUD 现订阅该信号生成提示文案。
- `Types.KILL_NAMES` 覆盖特殊怪物名：skeleton2→greater skeleton、eye→evil eye、deathknight→death knight；BOSS 固定 “You killed the skeleton king”。
- 其余怪物按首字母元音用 an/a：“You killed a rat / an ogre …”。

### 通知双行轮换（HUD.gd）
- 底栏通知由单行改为上下双 Label：新消息进上行，上一条下沉下行；重复触发重置 5 秒淡出计时，结束后两行一起隐藏。
- 修复点：Godot 4 无 `String.has()`，元音判定改用 `contains()`；`String.is_valid_int()` 仅用于剥离开头/结尾数字后缀。

## 22. 装备 tooltip 物品说明与品质色（2026-12-05）

### 数据（Types.gd）
- 新增 `ITEM_NAMES`（17 件装备/消耗品展示名）、`ITEM_DESCS`（一句话描述）、`QUALITY_TIERS`（7 档 Common→Ultimate，含颜色）。
- 助手：`get_item_display_name / get_item_description / item_rank / item_stat_line / item_quality`。攻防数值对齐服务端 `getWeaponLevel/getArmorLevel`：排名 +1，武器显示 `Attack N`、护甲显示 `Defense N`；消耗品显示 `Consumable`（火狐药水标 `Consumable · Buff`）。

### 展示（HUD.gd）
- tooltip 内容由单 Label 改为 `RichTextLabel`（Label 无 `bbcode_enabled`，不支持着色文本），开启 BBCode、按词换行、内容自适应高度。
- 三行排版：首行物品名按品质着色；第二行 `品质 · 属性/类型`（灰）；第三行描述（暗灰）。
- 品质按武器/护甲排名映射档位；未入排名的消耗品按 Common 处理。

## 23. Credits / About 弹页（2026-12-05）

### 入口与结构（HUD.gd）
- 帮助面板底部新增 `Credits` / `About` 两个按钮；点击打开对应居中弹页，互斥切换（打开任一弹页自动收起帮助面板与另一弹页），各自带「关闭」按钮。
- 通用工厂 `_make_info_panel(title, body_lines, min_size)`：标题居中 + `RichTextLabel` 正文（按词换行、自适应高度、鼠标穿透）+ 关闭按钮。

### 文案（对照 client/index.html）
- **Credits**：Little Workshop 出品；美术 Guillaume Lecollinet、代码 Franck Lecollinet；音乐 Gyrowolf / Dayjo / Freakified / Camoshark；Socket.IO 升级 Adrian Nenu；末尾标注本作为 Godot 4.7 非官方重制。
- **About**：多人浏览器冒险游戏介绍；HTML5 + WebSockets 技术说明；支持平台；源码地址 github.com/mozilla/BrowserQuest。
- 外链目前以纯文本展示，未接 `OS.open_url` 点击跳转；原版双栏配图布局简化为纵向段落。

## 24. 登录页三态（创建 / 读档 / 删除确认，2026-12-05）

### 状态机（login.gd）
- 对齐原版 `index.html` 的 createcharacter / loadcharacter / confirmation 三页：
  - **创建**：昵称输入框 + Play；空名时在状态栏提示，不连接。
  - **读档**：显示已存昵称 + Continue；旁挂「create a new character」「delete character」两个扁平按钮。
  - **删除确认**：警告文案 + Delete / Cancel；Delete 清空本地存档后回到创建态，Cancel 返回读档态。
- 进入登录场景时按本地是否已有昵称自动落在创建态或读档态。

### 存档与清理
- 昵称存 `user://settings.cfg` 的 `player.name`；成就解锁记录存同文件 `achievements` 段。
- `AchievementTracker.clear_all()`：清空解锁记录与各类计数，擦除 `achievements` 段并落盘；删除角色时连带擦除 `player` 段。
- 移除了旧的默认名 `tester` 与 0.6s 自动连入定时器，改为手动点击 Play/Continue 才连接。

### 取舍
- 读档面板暂只显示昵称，未还原原版角色头像立绘；服务端本身不做角色存档，进度持久化仅限本地昵称与成就。

## 25. 怪物按种类独立动画/移动速度（2026-12-05）

### 数据（Types.gd）
- 新增 `MOB_SPEEDS`：13 种怪物的 `move / atk / walk / idle` 毫秒覆盖值，逐项对照 `client/js/mobs.js`；缺省项回落到角色基值（atk 50 / walk 100 / idle 450 / move 120 ms）。
- `get_mob_speed_ms(kind, key)` 取覆盖值，无覆盖返回 -1。

### 表现（Entity.gd）
- 实体维护 `_spd_atk/_spd_walk/_spd_idle/_spd_move`，`setup` 时仅 `mob` 类别查表覆盖，玩家/NPC 沿用基值。
- 帧间隔 `_state_duration()` 改用各自 atk/walk/idle 速度；`apply_move` 每格补间时长与 walk 状态时长改用 `move` 速度（原先固定 0.12s / 0.18s）。
- 回收对象池时四个速度重置为基值。

### 备注
- 原版 `moveSpeed` 为每格过渡时长（updater.js 传入 movement.start 的 duration），atk/walk/idle 为动画帧间隔，二者已分开处理。
- 怪物 `shadowOffsetY` 等局部偏移尚未逐个移植，留待外观细节复核。

## 26. BGM 目录约定与循环播放（2026-12-05）

### 现状
- 原版仓库本身未随附受版权保护的背景音乐（作者 Gyrowolf / Dayjo / Freakified / Camoshark），工程内无法直接复制出可用曲目。

### 代码对齐（audioManager.gd）
- 音乐路径改为原版布局 `res://audio/music/<id>.ogg`（原先 `audio/music_<id>.ogg`）。
- 加载曲目后开启 `AudioStreamOggVorbis.loop`；静音开关关闭时停掉 BGM，重新打开后续播当前区域曲目。
- 缺文件仍静默停止、不报错；`audio/music/README.md` 列出 7 个区域对应文件名（village / forest / cave / beach / desert / lavaland / boss）。
- 待用户自备 OGG 曲目放入该目录即可生效。

## 27. 导出配置（2026-12-05）

### 预设（export_presets.cfg）
- 新增 **Windows Desktop**（x86_64，控制台包装）与 **macOS**（ad-hoc 签名、games 分类）两个预设，输出到 `build/windows`、`build/macos`。
- 模板版本 `4.7.2.stable` 已安装并匹配；工程为纯 GDScript，无 GDExtension / 原生库需随附。
- `project.godot` 补 `config/version="1.0.0"`；`.gitignore` 排除 `build/` 与自备 BGM `audio/music/*.ogg`。

### 验证
- 无头 `--export-release "Windows Desktop"` 成功产出 `GodotBrowserQuest.exe`（约 104MB）+ `.pck`（约 7.5MB）；macOS 预设语法同构，未在本机交叉导出。
- 注意：客户端当前连接写死 `127.0.0.1:8000`，打包分发前需把服务端地址改为可配置/远程地址。

## 28. 地图边缘瓦静态审计（2026-12-05）

### 已核对（代码/数据层）
- 同格多元素瓦片按下标 `j` 拆分到 `_static_layers[j]` / `_high_layers[j]`，overlay 边缘过渡瓦不会被同格后写覆盖（第 15 节修复后未回退）。
- 图集 `tilesheet.png` 为 20 列 × 98 行、单瓦 48px；`_atlas` 用 `gid-1` 取模列数换算行列，映射正确。
- 解析阶段保留数组全部非空 gid；此前离线对账静态层/高瓦落格数与 Python 统计一致，无整层丢瓦。

### 待真机复核
- 熔岩 / 沙漠 / 海滩 / 洞穴等分区的沙草、水草交界个别直角边缘缺口，仍需真机绕图逐区对照原版静态页；无头环境为哑渲染，无法据此判图。

## 29. 服务端地址可配置（2026-12-05）

### 落地（networkManager.gd / login.gd）
- 默认地址常量 `DEFAULT_URL = "http://127.0.0.1:8000"`；`_ready()` 从 `user://settings.cfg` 的 `server/url` 段读取已保存地址，缺失回落到默认。
- 新增 `get_server_url()` / `set_server_url(raw)`：归一化（去首尾空格；空串回落默认；无 `http://`/`https://` 前缀自动补 `http://`；去尾部斜杠），写回配置并同步 `client.base_url`。
- `connect_server(url="")`：传非空地址时先 `set_server_url` 落盘再连接；不传则沿用当前已保存地址。断线重试 `_on_retry_timeout()` 沿用当前 `base_url`。
- 登录「创建角色」面板加服务端地址输入框，预填当前地址；Play 时把输入值传入 `connect_server`；「继续」沿用上次保存的地址。

### 校验
- 无头 `--import` 与 `login.tscn` 跑帧无脚本错误（仅正常 RID 泄漏提示）。
- 其他存档段（`player` / `achievements` / `audio`）由 ConfigFile 读写保留，不受 `server` 段影响。

## 30. NPC 独立速度 + 游戏内设置面板（2026-12-05）

### NPC 速度（Types.gd / Entity.gd）
- 对照 `client/js/npcs.js`：仅 NYAN `idleSpeed=50`、SORCERER `idleSpeed=150` 覆盖，其余 NPC 回落角色基值（atk50/walk100/idle450/move120）。
- 新增 `NPC_SPEEDS` 字典 + `get_npc_speed_ms(kind, key)`；`_resolve_speed()` 在 `category == "npc"` 时查表，未覆盖项沿用基值。

### 设置面板（HUD.gd）
- 帮助面板链接行新增「Settings」入口；与 Credits/About 互斥切换（打开任一弹页其余隐藏）。
- 面板内容：启用声音 CheckBox（同步 `AudioManager.set_enabled` 并刷新底栏静音图标）、音量 HSlider（-40~0 dB，直连 `AudioManager.set_volume`）、服务端地址 LineEdit + 保存按钮（`NetworkManager.set_server_url` 落盘，提示下次连接生效）。
- 音频开关/音量与既有持久化共用 `settings.cfg` 的 `audio` 段；地址复用第 29 节 `server/url` 段。

### 校验
- 无头 `--import` 与 `game.tscn` 跑帧无脚本错误（仅正常 RID 泄漏提示）。

## 31. 成就计数持久化（2026-12-05）

### 落地（achievementTracker.gd）
- `rat / skeleton / kills / damage / revives` 五项累计计数写入 `settings.cfg` 的 `achievements` 段（同名键），启动 `_load()` 读回；`_save()` 同时写解锁记录与计数。
- `_check_thresholds()` 末尾落盘，未达解锁阈值的增量也会跨会话保留；`_attackers` 是脱战判定的临时战斗状态，不落盘。
- 删除角色 `clear_all()` 仍整段擦除 `achievements` 并清零全部计数，行为不变。

### 校验
- 无头 `--import` 与 `game.tscn` 跑帧无脚本错误（仅正常 RID 泄漏提示）。

## 32. 视口分辨率对齐登录稿（2026-12-06）

### 现象与根因
- 登录页在窗口里只剩右半/被裁切。登录场景美术与坐标按 1920×1080 编排（背景 1920×1080、logo/羊皮纸中心 x=960、代码表单面板写死 `(750,360)`），而 `project.godot` 内部视口曾被改成 1280×720，固定坐标在 1280 空间偏右、羊皮纸（宽 1266）与 logo 被右/下边缘裁掉。
- 与 `aspect=expand` 无关：expand 只负责等比填满窗口，不按半幅裁切；keep 会留黑边、expand 填满、ignore 会变形。

### 落地
- 视口恢复为 `viewport_width=1920 / viewport_height=1080`，`mode="canvas_items"`、`aspect="expand"` 保持不变。世界地图走相机跟随、HUD 按 `vw/vh` 动态布局，不依赖固定视口尺寸；HUD 兜底值本就是 1920×1080。
- 若后续要以 720p 为设计目标，应改为登录页响应式（背景全屏锚定、logo/面板按视口居中 relayout），而不是只压视口尺寸。

### 校验
- 无头 `--import` 与 `login.tscn` 跑帧无脚本错误（仅正常 RID 泄漏提示）；实际排版仍需真机开窗确认。

## 33. 登录页按钮/输入框样式与遗留节点清理（2026-12-06）

### 现象
- 读档页残留遗留的 “hello world” 标签和角色小图浮在羊皮纸上；主按钮是 Godot 默认灰条；文字链接发白、对比过低；输入框为默认白底。

### 落地（login.gd）
- 隐藏遗留节点：默认名输入框、旧按钮、“or”/“create a new character” 旧标签、旧角色头像 TextureRect；状态标签初始隐藏，`_set_status` 有内容才显示。
- 输入框统一走 `_style_input`：居中、半透明深底、深色描边、浅色文字 + 灰色占位符。
- 主操作按钮走 `_make_sprite_button`（TextureButton + 图集帧）：创建/读档继续共用 PLAY 帧，删除确认用 DELETE 帧，按压态切对应深色帧；链接按钮（新建/删除/Cancel）走 `_make_link_button`：扁平灰字、悬停转红。
- 面板按视口宽高水平居中、纵向 38% 处排布，不再写死 `(750,360)`。

### 备注
- 按钮帧直接从 `spritesheet.png`（×3 原图）裁切：PLAY `(687,0,375,153)`、PLAY 按压 `(687,459,375,153)`、DELETE `(687,153,375,153)`、DELETE 按压 `(0,2178,375,153)`，坐标对齐原版 CSS `.play`/`.delete`。原版创建态与读档态用的是同一个 PLAY 按钮，不存在 “Continue” 文字按钮。
- 读档页补角色预览：`_make_avatar()` 取 `clotharmor` 的 `idle_down` 第 0 帧（正面待机），96×96 居中显示在名字上方；当前存档只存昵称，未持久化装备外观，故预览固定为初始布甲形象。
- 文字配色对齐羊皮纸浅底：标题/角色名/正文/链接/输入文字统一深灰 `#373737`，链接悬停红 `#d83939`，占位符灰褐 `#8c8778`；标题 30、角色名 24、正文/链接/状态 18、输入 20。
- 读档页两个次级链接（新建角色 / 删除角色）改为 HBox 并排，放在 PLAY 按钮下方一行，间距 28。

### 校验
- 无头 `--import` 与 `login.tscn` 跑帧无脚本错误（仅正常 RID 泄漏提示）；配色与间距仍需真机开窗目检。

## 34. 门/传送门链路静态核对与传送落地补完（2026-12-06）

### 结论：房屋不可进入是原版设计
- 仓库仅一张世界地图，无室内地图；84 个 `doors` 全部为区域衔接/传送门。村庄房屋棕色正门不在门数据内，门后是墙体碰撞。复刻保持忠实，不做自定义室内。

### 数据层审计（离线脚本，84 门）
- 无落点越界、无落点格碰撞、无非法 `to` 朝向、无重复源；客户端/服务端门坐标集合 1:1 一致。
- 反向门不配对/落点差一格集中在洞穴交汇区与偏移出口，对照原版数据即如此，属地图设计，不改。

### 代码层补完（对照 `client/js/game.js` 1179–1231）
- `Entity.gd`：移动补间改为成员 `_move_tween`，`apply_move` 前先杀旧补间；`apply_teleport` 落地前杀在飞补间，避免传送瞬间被旧走格补间拖回；回收时一并清理。
- `EntityManager.gd`：新增公开 `refresh_sort(entity)`，供传送后按新格子重算高原层级与遮挡。
- `GameScene.gd._check_door`：落地后清空寻路队列 `_move_path` 与待交互 `_target/_loot_target/_chest_target`，隐藏光标/悬停框；重算本地玩家排序；传送门（`portal`）播 `teleport` 音效；调用 `AchievementTracker.on_local_teleport()` 对齐原版脱战与 COWARD 判定；随后 `send_teleport` + `send_zone`，`_after_player_moved` 在新落点跑检查点/音乐/区域成就。
- `achievementTracker.gd`：脱战判定抽为 `_clear_attackers(is_self)`，新增本地踩门入口 `on_local_teleport()`；远程 `Events.teleport` 链路不变。
- 相机：原先开启 `position_smoothing_enabled`，传送落点跳变后平滑插值导致镜头整片“飞”过地图。对照原版相机为直接定位、无飞行动画，已关闭平滑；`_check_door` 落地后立即把 `camera.global_position` 对齐玩家落点，切区瞬间不拖尾。
- HUD 不可见根因：底栏是 Control，却被挂在受相机影响的 `Node2D` 世界节点下，随相机世界变换被甩出屏幕；已新增独立 `CanvasLayer`（layer=10）承载 HUD，作为屏幕空间 UI，不再跟随地图平移。

### 校验
- 无头 `--import` 与 `game.tscn` 跑帧无脚本错误（仅正常 RID 泄漏提示）。

### 待真机复验
- 84 门实际往返落点/朝向、双向往返、换区实体列表刷新；传送门漩涡气泡表现（原版 portal 分支另有 `assignBubbleTo`，当前未复刻）；传送瞬间连续移动不回跳。

## 35. 室内空瓦被渲染成灰块/错位图块（2026-12-06）

### 现象
- 进入洞穴/室内片区后，墙体外侧、房间之间的空白格出现灰色方块；相邻区域瓦片被错位贴出。离线统计 `world_client.json` 共 11772 个 gid=0 空格。

### 根因
- 原版 `renderer.drawTile` 对空格（-1）直接跳过，不画任何图；Godot 侧 `_classify_tile` 只跳过 `id < 0`，gid=0 仍进入 `set_cell`，`_atlas(0)` 返回槽位 `(-1,-1)`，被 Godot 当成默认/空图集槽位渲染成灰块；越界 gid 还会按列取模回卷到错误瓦片。

### 落地（`script/world/MapManager.gd`）
- 新增 `_max_slot = 图集列数 × 行数`；`_classify_tile` 对 `id <= 0` 或 `id > _max_slot` 直接跳过，不写格子。
- `_register_animated_cell` 同样加空格/越界兜底，动画帧推进不写入非法槽位。

### 校验
- 无头 `--import` 与 `map_test.tscn` 跑 30 帧：`[Map] 加载完成 172x314`，无脚本错误（仅正常退出 RID/ObjectDB 泄漏提示）。

### 备注
- 同屏边缘露出的相邻房间属原版相机视野内正常可见（单张世界地图，无室内分区裁剪）；原版 `renderer.js` 也未做房间级遮罩。

## 36. 气泡 StyleBox 报错 + 空区透灰底色（2026-12-06）

### 现象
- 点击实体触发 `show_bubble` 报 `Invalid assignment of property or key 'corner_radius_all' ... on StyleBoxFlat`（Entity.gd:388）。
- 室内房间外围、上下空区透出 Godot 默认灰底（76,76,76），形成截图里的灰块/灰条。

### 根因
- Godot 4 的 `StyleBoxFlat` 没有 `corner_radius_all / content_margin_all / border_width_all` 可写属性，必须走 `set_corner_radius_all / set_content_margin_all / set_border_width_all` 方法。
- 工程未设默认清屏色，空瓦（gid 0）区域直接露出视口默认灰；原版网页 `body` 底色为 `#111`，背景画布 `#000`。

### 落地
- `Entity.gd.show_bubble`：三个圆角/边距/边框宽度改为方法调用。
- `project.godot`：`rendering/environment/defaults/default_clear_color=Color(0.067,0.067,0.067,1)`（#111），空区与原版底色一致。
- 离线截屏复核：房外空区由灰 76 变为 #111；地图数据与原版 `client/maps/world_client.json` 逐格一致，房间外圈深色平台底瓦（gid4）为原版地图自带，不剔除。

### 校验
- 无头 `--import` 与 `map_test.tscn` 跑 20 帧无脚本/解析错误（仅退出 RID 泄漏提示）。

## 37. 点击怪物追击/攻击链路补完（2026-12-06）

### 现象
- 点怪物只选中、不出手；攻击原先只能靠空格。对照原版 `game.js click()`：点 `Mob` 直接 `makePlayerAttack`（建立攻击链接 + sendAttack），近身自动出手、距离不够自动走近。

### 落地（`GameScene.gd`）
- `_on_click` 新增 `"mob"` 分支：`_select_target(e)` 后立即 `_try_attack()`；其余实体维持原选中行为。
- 新增 `_engage_target()`：每物理帧检查当前锁定目标仍在场且为 `mob`，不在则清空；在场则交 `_try_attack()`。
- `_physics_process`：键盘手动移动优先并清点击路径；无手动输入、路径为空时进入 `_engage_target()` 持续追击/出手；路径存在时沿队列走格。
- `_try_attack` 距离不足时仅在寻路队列为空时重建路径，避免每帧重复寻路；近身按 `ATTACK_INTERVAL` 出手，首次接触发 `send_attack`，之后 `send_hit`。
- `_on_entity_gone` 补清 `_target`，怪物销毁后不再追空目标。

### 校验
- 无头 `--import` 与 `game.tscn` 跑 20 帧无脚本/解析错误。
- 待真机复验：点怪走近后自动挥砍、仇恨/脱战、击杀后目标清除、手动走位打断追击。

## 38. 相机视野对齐原版 30×14 格，独立房间不再同屏（2026-12-06）

### 现象
- 进入木地板/地毯房间后，画面左侧另一个空房间黑块、下方宝箱房仍同屏露出；房间本应是独立场景，看不到相距较远的其他房间。

### 根因
- 原版 `Camera.rescale` 桌面端固定 `gridW=30、gridH=14`（格），画布只绘制这一视野内的瓦。Godot 侧视口 1920×1080、格 48px，等于横向 40 格、纵向 22.5 格，视野明显大于原版，把分离布置在虚空中的邻室/洞穴一并带进画面。

### 落地
- `GameScene.gd`：新增 `VIEW_TILES_X=30 / VIEW_TILES_Y=14`；`_apply_camera_fov()` 按视口尺寸取 `min(vw/(30*48), vh/(14*48))` 设置 `camera.zoom`，相机直接定位、不平滑。
- 实体可见性裁剪范围改为 `视口尺寸 / camera.zoom`，避免缩放后仍按原始视口剔除仍在画面内的实体。
- `MapTest.gd` 套用同一 FOV 缩放，便于离线对照。

### 校验
- 离线截屏：办公室房间填满视野，左侧空房间与下方宝箱房不再进入画面；无头 `game.tscn / map_test.tscn` 跑帧无脚本/解析错误。
- 待真机复验：野外大地图跟随手感、相机边界、室内/洞穴邻室是否都被正确裁出画面。

## 39. 修复特效池失效实例报错，追击改为原版正交相邻出手（2026-12-06）

### 现象
- 命中火花入站时栈：`EffectSprite.obtain()` → `Entity.play_sparks()` → `EntityManager._on_attack()`，报 `Trying to assign invalid previously freed instance`。
- 战斗时玩家没有贴近怪物，走位不到怪物旁边。

### 根因
- 静态对象池 `_pool` 残留已被释放的实例（旧实体/场景退出时子节点被 free，池引用未清）；`obtain()` 直接 `pop_back()` 取出失效实例并赋值。
- 我方攻击距离用 `ATTACK_RANGE = 格×2.2` 欧氏像素距离，允许隔着两格出手；原版 `canReachTarget()` 只认 `isAdjacentNonDiagonal`（网格 dx+dy==1，正交相邻、非对角），距离不够必须先走到怪物旁边的空格。

### 落地
- `EffectSprite.gd`：`obtain()` 弹池时先存无类型 Variant 再 `is_instance_valid` 校验（直接赋给类型变量会在赋值瞬间先报失效实例错），失效实例丢弃后新建；`EntityManager._obtain()` 同样改为无类型取值加失效校验，避免同类问题。
- `GameScene.gd`：攻击判定改为网格正交相邻 `dx+dy==1`；距离不足时寻路到怪物四周可站立、离玩家最近的正交空格（`_adjacent_free_cell`），不再直接走到怪物格上；删除未再使用的 `ATTACK_RANGE` 常量。
- 键盘手动走位时清空锁定目标与 `_engaged_id`，对齐原版 `go()` 打断追击。

### 校验
- 无头 `--import` 与 `game.tscn / map_test.tscn` 跑帧无脚本/解析错误；退出 RID/ObjectDB leak 属无头正常现象。
- 待真机复验：点怪走近后在侧面相邻格自动挥砍、怪物走动后重新贴位、击杀清目标、手动走位打断追击。

## 40. 自定义鼠标指针（剑/对话/拾取/手）与相机跟随核对（2026-12-06）

### 现象
- 原版悬停敌人时鼠标指针变成剑、NPC 变对话、物品/宝箱变拾取、地面为手；Godot 侧一直用系统光标，悬停不切换。
- 反馈：相机当前像是固定在一片区域，要求玩家走出该区域后相机跟随平移到下一区域。

### 落地
- `GameScene.gd`：新增屏幕空间 `CanvasLayer` 上的自定义指针 `_pointer`；隐藏系统光标，指针跟随 `get_mouse_position()`；按悬停实体类别切换 `hand / sword / talk / loot`（对齐原版 `updateCursorLogic`）。退出场景恢复系统光标。
- 相机核对：`_process` 每帧把相机定位到本地玩家 `global_position`（无平滑），视野仍按 30×14 格 FOV；`camera.make_current()` 显式设为当前相机，避免画面停在原点；相机随玩家平移，不锁死在初始区域。地图边界限制按世界像素设置。

### 校验
- 无头 `--import` 与 `game.tscn` 跑帧无脚本/解析错误。
- 待真机复验：悬停怪/NPC/物品/地面指针切换是否正确；玩家走离出生点后相机是否随人平移；指针在 HUD/聊天输入上的表现。

## 41. 怪物反击扣血链路修复 + 血条样式对齐（2026-12-06）

### 现象
- 战斗时怪物不反击玩家、不掉血。
- 底部 HUD 与原版差距大；血条配色/尺寸需对齐。

### 根因
- 入站 `ATTACK(attackerId, targetId)` 只播了攻击/火花，没有回写攻击者的 `target`；客户端邻近上报 HURT 的判断依赖 `mob.target == 本地玩家 id`，导致永远不满足，服务端收不到扣血请求。
- 血条填充误用绿→红渐变；原版恒为红色 `#d83939`（受伤白闪未移植）。

### 落地
- `EntityManager._on_attack`：回写 `attacker.target = target_id`；怪物打到本地玩家且受害者非无敌时 `send_hurt(attacker_id)`；实体移除时清空其他实体对它的 target 引用。
- `HUD.gd`：底栏高度 51px（原版）；血条填充恒为 `#d83939`，框/填充/文字几何按原版 306×39 框内布局微调。

### 校验
- 无头 `game.tscn` 跑帧无脚本/解析错误。
- 待真机复验：被怪近身时是否掉血、血条宽度随血量收缩、击杀/脱战后仇恨清除；底栏装备槽/按钮像素间距与原版仍需对照原版截图细调。

## 42. NPC 走近对话链路

### 现象
- 点 NPC 不论远近都直接弹气泡；缺少原版“走远先走过去、到位再开口”，也没接 npc 音效与小对话成就钩子。

### 对照原版
- `game.js` click：NPC 不相邻 → `makePlayerTalkTo(npc)`（setTarget + follow 走近）；相邻 → `makeNpcTalk(npc)`（`npc.talk()` 出气泡、播 `npc` 音效、空台词播 `npc-end`、解锁 `SMALL_TALK`）；到位后 tick 内若 target 仍是 NPC 则触发对话。

### 落地
- `GameScene.gd`：`_on_click` npc 分支改为先 `_select_target`；相邻直接 `_talk_to_npc`，否则寻路到 NPC 正交相邻空格；`_engage_target` 支持 npc 目标，到位触发对话、距离不足补路。
- 新增 `_is_adjacent`（正交相邻 dx+dy==1）、`_talk_to_npc`（循环台词、气泡、npc/npc-end 音效、SMALL_TALK、RICK 位置成就）、`_talked_id` 防到位后每帧重复弹气泡；切换目标/键盘走位/重建玩家时清空。

### 校验
- 无头 import 无脚本/解析错误（仅 RID 泄漏）。
- 待真机复验：点远处 NPC 走近后开口、重复点击循环台词、无台词 NPC 播 npc-end；气泡跟随 NPC 移动。

## 43. 相机区域固定 / 受伤反馈 / 攻击动画 / 气泡样式 / 目的地光标

### 相机（对齐原版 focusEntity）
- 去掉 `_process` 每帧把相机贴到玩家；新增 `_focus_camera_to_region()`：按 (30-2)×(14-2)=28×12 格对齐块吸附相机（块坐标 `floor((grid-1)/block)*block`，左下角钳制 ≥0），进场与传送/换区后各调用一次。视野仍 30×14 格，保留边界限制。

### 玩家受伤反馈
- `_on_health` 对比新旧血量：掉血 → `hurt_flash()` 白闪 75ms + 播 `hurt` 音效 + 红色受击飘字 + `AchievementTracker.note_damage_taken()` 累计 MEATSHIELD 阈值；回血（非 regen）飘绿色 +字。
- 新增 `Entity.hurt_flash()`（高亮白闪，区别于其他实体的红色 `flash_hurt`）；`DAMAGE` 为对怪造成伤害，不再计入承受伤害统计。

### 攻击动画
- 入站 `ATTACK` 先按目标格相对方位设置攻击者朝向，再播 `atk`；补 `_orientation_toward`。玩家出手随机播 `hit1/hit2` 音效。已核对主要怪/玩家精灵表含 `atk_down/up/right` 帧。

### 气泡样式
- 对齐原版 CSS：深灰半透明底 `rgba(45,45,45,0.8)`、浅色字 `rgba(255,255,255,0.8)`、8px 圆角、下方三角尾巴；气泡/尾巴 modulate 固定白色，不继承实体受伤/选中着色；到期一并隐藏。

### 目的地光标
- 普通地面寻路到达（或断路）后收起目的地光标；拾取/开箱仍由各自更新流程隐藏；悬停框与目的地光标分离。

### 校验
- 无头 import 无脚本/解析错误（仅 RID 泄漏）。
- 待真机复验：同一区域走动镜头不动、跨块才跳镜；被怪打白闪+音效+红飘字；怪物出手转身挥砍；气泡深底浅字带尾巴；走到目的地光标消失。



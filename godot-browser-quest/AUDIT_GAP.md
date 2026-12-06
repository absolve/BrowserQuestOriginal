# 原版行为 vs Godot 客户端实现差距审计

> 范围：本轮反馈的 5 个问题（点击目标框、玩家受伤动画、敌人攻击动画、相机跟随、NPC 气泡），附已核对的整体链路状态。
> 原版源码：`E:\BrowserQuestOriginal\client\js\`；我方：`E:\BrowserQuestOriginal\godot-browser-quest\script\`。

## 一、问题清单与根因

### 1. 点击目的地绿色框（目标光标）

**原版行为**
- 悬停高亮：`renderer.js drawTargetCell()` 始终在鼠标所在格画高亮（`targetCellVisible`），区分可走/受阻颜色。
- 点击后：`makePlayerGoTo(x,y)` 记录 `previousClickPosition`，目标格上显示 `target` 精灵；走到目标格后清除（`game.js` 1528-1530：实体到达点击格后 `previousClickPosition = {}`）。
- 再次点击同一格不重复触发（`game.js` 2221-2226 去重）。

**我方现状**
- `GameScene.gd`：`_cursor`（target 精灵）在 `_show_cursor(cell)` 显示；`_hover_box` 是悬停格边框。
- 寻路失败/清目标时 `_hide_cursor()`；普通走到目的地后光标是否清除，依赖 `_move_path` 清空后的分支，逻辑分散在 `_step_toward` / `_update_loot_target` / `_update_chest_target` 三处，到达时机不一致。

**根因**
- 目的地光标生命周期没有统一收口：应在「到达目标格」时隐藏，而不是在寻路队列刚清空、或中途受阻时提前隐藏；悬停框与目的地光标两套显示条件混在一起。

**修复方向**
- 增加统一的「目的地光标」状态：记录目标格与是否到达；`_physics_process` 每帧判断玩家格 == 目标格 → 隐藏光标；受阻/换目标/键盘走位时立即隐藏。
- 悬停框（鼠标格）与目的地光标（点击格）分开维护，互不覆盖。

**优先级**：中（表现问题，不影响玩法）。

---

### 2. 玩家受伤没有动画

**原版行为**（`game.js` 1667-1693 `onPlayerChangeHealth`）
- 服务端推 `HEALTH(points, isRegen)`；客户端比较 `points` 与当前 `hitPoints`：
  - `points < 当前血量`（受伤）：`player.hurt()` 切到白色受伤精灵 75ms（`character.js` 686-700 `hurt/stopHurting`，`hurtSprite` 预生成白模）；播 `hurt` 音效；头顶飘红色「受到伤害」数字；累计伤害；解锁 `MEATSHIELD`。
  - `points > 当前血量`（治疗）：飘绿色 +数字。
- 受伤白闪是独立的 hurtSprite 切换，不是改颜色。

**我方现状**
- `EntityManager._on_health(points, _is_regen)`（282-285）只调 `e.set_hp(points)`，没有新旧血量比较，没有受伤白闪、没有 hurt 音效、没有玩家受伤飘字、没有 MEATSHIELD 钩子。
- `flash_hurt()`（`Entity.gd` 549-556）只是把 modulate 压成红色 0.1s，且只在 `_on_hurt` / `apply_damage` 路径触发；本地玩家走 `HEALTH` 路径不会进。
- `_on_hurt(id)`（275-279）：注意原版 `HURT` 是**客户端出站**消息（被怪打后上报服务端），入站并没有 HURT；入站受害者反馈走 `DAMAGE(id,dmg)`（其他实体）与 `HEALTH`（本地玩家）。我方把 HURT 当入站处理，方向需要复核。

**根因**
- 本地玩家受伤反馈完全挂在 `HEALTH` 比较上，我方漏了这段比较与 hurt 表现；受伤表现用红色 modulate 代替了原版白模闪帧。

**修复方向**
- `_on_health`：记录旧血量，`points < 旧值` → 本地玩家 `hurt_flash()`（白模/白闪 75ms）+ 播 `hurt` 音效 + 红色受击飘字 + `MEATSHIELD` 成就；`points > 旧值` → 绿色治疗飘字。
- 复核 `HURT` 入站/出站方向，避免重复扣血或误触发。
- 白模闪帧：可用 modulate 白色 + 短暂高亮近似；若要完全一致需按原版 `sprite.getHurtSprite()` 生成反色精灵。

**优先级**：高（战斗反馈核心）。

---

### 3. 敌人（及玩家）攻击动画不明显

**原版行为**
- `character.js hit(orientation)`：先 `setOrientation(orientation)` 面向目标，再 `animate("atk", atkSpeed, 1)` 播一次攻击帧。
- `game.js` 攻击 tick 2365-2382：可攻击时 `character.hit()`；玩家出手播 `hit1/hit2` 音效；`createAttackLink(attacker,target)` 在目标身上播命中火花。
- 攻击动画是带方向的 `atk_down/up/right`，播完回到 idle。

**我方现状**
- `EntityManager._on_attack(attacker_id, target_id)`（220-233）：回写 `attacker.target`，调 `attacker.play_attack()`，目标播火花 + 闪标记。
- `Entity.play_attack()`（366-368）只 `_play_state("atk")`，**没有先把朝向转到目标**；`_play_state("atk")` 候选 `atk_<suffix>`，若该精灵表没有对应方向 atk 帧，回退 `idle_<suffix>`，看起来就像没出攻击动作。
- 玩家出手 `GameScene.gd` 608 `player.play_attack()`，同样未面向目标；攻击音效在 `_try_attack` 路径里需复核是否播放。

**根因**
- ① 攻击者没有转向目标，方向后缀对不上；② 缺少「该精灵是否真有 atk 帧」的核对，回退到 idle 后无表现；③ 攻击音效/火花与动画时序可能错位。

**修复方向**
- `_on_attack`：按目标格相对攻击者格计算朝向，先 `set_orientation`，再 `play_attack()`。
- 核对各 mob/player 精灵表 `animations` 里是否存在 `atk_down/up/right`；缺失的在 SpriteData 层补回退（至少挥武器动作帧）。
- 出手时按原版随机播 `hit1/hit2` 音效；攻击动画 0.25s 后回 idle（现有逻辑保留）。

**优先级**：高（战斗观感核心）。

---

### 4. 相机：当前每帧跟随玩家，原版是按区域固定

**原版行为**（`camera.js` + `game.js`）
- 桌面视野 `gridW=30, gridH=14`。
- `lookAt(entity)` 是「居中对准」，但主循环里**并不每帧调用**；正常游玩相机位置固定。
- `focusEntity(entity)`（camera.js 117-124）：把相机吸附到按区域对齐的块上，块尺寸 `w=gridW-2=28`、`h=gridH-2=12`，坐标 `floor((gridX-1)/w)*w`、`floor((gridY-1)/h)*h`。
- 只有换区/传送后 `resetCamera()` → `focusEntity(player)`（game.js 938、1197、2517-2519）；传送门可直接用目标点 `cameraX/cameraY`。
- 效果：玩家在同一区域块内走动时镜头不动，走到相邻区域块边缘才整体跳到下一块。

**我方现状**
- `GameScene._process` 719-722：每帧 `camera.global_position = player.global_position`，即始终把玩家放屏幕中心，平滑/非平滑都在跟。
- 传送落点（685）也直接把相机贴到玩家。
- 视野 FOV 已对齐 30×14（`VIEW_TILES_X/Y`），但相机定位策略是「居中跟随」而非「区域块固定」。

**根因**
- 缺 `focusEntity` 区域块吸附；误把 `lookAt` 当成持续跟随策略。

**修复方向**
- 新增 `_focus_camera_to_region()`：按 28×12 对齐块算相机格坐标，换算世界坐标定位（相机中心需结合视口半宽）。
- 初始进场、传送/换区后调用一次；`_process` 不再每帧贴玩家。
- 保留相机边界限制（`limit_*`），避免块边缘露出地图外。
- 待真机确认：室内小房间是否落在同一个 28×12 块内，必要时按原版块参数微调。

**优先级**：高（用户明确反馈，影响整体观感）。

---

### 5. NPC 对话气泡显示异常

**原版行为**（`main.css` 244-245、`bubble.js`）
- 样式：背景 `rgba(45,45,45,0.8)` 深灰半透明；文字 `rgba(255,255,255,0.8)` 浅色；圆角 8px；下方小三角尾巴 `thingy.png`。
- 气泡挂在实体上跟随移动（`assignBubbleTo(character)`）；生命周期 5 秒；重复说话重置计时并换文本。
- 文本用像素字体 `GraphicPixel`。

**我方现状**
- `Entity.show_bubble()`（378-404）：`PanelContainer` 背景白 0.92、黑字、4px 圆角、无尾巴；`custom_minimum_size=90` 固定宽；位置 `-46` 偏移。
- 截图里气泡底色偏黄、文字发暗发绿，和原版深底浅字不符；气泡与 NPC/玩家身体重叠，垂直偏移不够。

**根因**
- 气泡配色/圆角/尾巴未按原版 CSS 移植；文字颜色未显式设置，继承了主题/实体 modulate；定位偏移与精灵高度不匹配。

**修复方向**
- 背景改 `Color(45,45,45,0.8)`，文字显式浅色 `Color(1,1,1,0.8)`；圆角 8；补一个小三角尾巴（纯色多边形或 `thingy.png` 切片）。
- 气泡用独立 modulate，不继承实体受伤/选中着色；按精灵高度调头顶偏移与水平居中；多行自动换行宽度按台词长度。
- 复核气泡 z_index 始终在实体之上。

**优先级**：中（表现问题，对话链路已通）。

---

## 二、已核对正常的链路（避免重复排查）

- 网络握手 / 登录三态 / 断线重连：已接。
- 地图渲染、逐格数据与 `world_client.json` 一致；空 gid=0 跳过；清屏底色 `#111`；30×14 视野裁剪。
- 实体生成：服务端 `LIST → 客户端 WHO → SPAWN` 链路通；12 种怪在 Types 全部归 `mob`；按区域分组流式下发，远怪不加载（离线 `map_test` 无怪属正常）。
- 点击追击：正交相邻才出手；距离不足寻路到目标四周可站立空格；键盘走位打断追击。
- 怪物反击：入站 `ATTACK` 回写攻击者 `target`；近身打到本地玩家且非无敌时 `send_hurt`；实体移除清空他人 target 引用；旧的每秒轮询重复扣血已移除。
- 特效对象池 / 实体主对象池：取值先无类型 Variant + `is_instance_valid` 判活，已修失效实例报错。
- 自定义指针：悬停怪=剑、NPC=对话、物品/宝箱=拾取、地面=手。
- NPC 对话流程：走远先走相邻格再开口；相邻直接说；台词循环；`npc/npc-end` 音效；`SMALL_TALK`、Rick 位置成就。
- 成就持久化、装备槽/tooltip、聊天、开箱掉落拾取换装、药水回血飘字、门/检查点/音乐区、阴影、高原排序：已落地（部分待真机复验）。

## 三、建议修复顺序

1. **相机区域固定**（改动集中、观感最明显）。
2. **玩家受伤反馈**（白闪 + hurt 音效 + 受击飘字 + MEATSHIELD）。
3. **攻击动画**（转向目标 + 核对 atk 帧 + 攻击音效）。
4. **NPC 气泡样式**（深底浅字 + 尾巴 + 定位）。
5. **目的地光标生命周期**统一收口。

## 四、待真机复验项（无头看不出网络/画面）

- 点怪走近后侧面相邻自动挥砍；怪物走动重新贴位；击杀清目标；手动走位打断追击。
- 被怪近身掉血、仇恨/脱战、死亡二次重生。
- 室内/洞穴邻室是否被 30×14 视野正确裁出。
- 悬停白/红框、tooltip 三行与品质色；真实开箱→掉落→拾取换装；药水回血；断线重连。

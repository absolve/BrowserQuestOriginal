# 可清理 / 暂未使用文件标记清单

> 原则：本清单只做标记，**未删除任何文件**。删除前请先确认；`.godot/` 与 `*.import` 已在 `.gitignore` 中忽略。
> 工程根：`E:\BrowserQuestOriginal\godot-browser-quest\`

## A. 早期残留（已于本轮删除）

主场景为 `res://scene/login.tscn`，登录后切 `game.tscn`，HUD 用 `hud.tscn`；以下文件不在任何加载/跳转链路上，已删除。

| 文件 | 说明 | 状态 |
| --- | --- | --- |
| `scene/main.tscn` | 早期空入口场景，挂 `script/main.gd`，未被 `project.godot` 或任何脚本引用 | 已删除 |
| `script/main.gd` | 空 Node2D 脚本（仅一行 `extends Node2D`） | 已删除 |
| `script/main.gd.uid` | 上面脚本的 Godot UID 元数据，随脚本一起删 | 已删除 |

## B. 开发调试专用（发布包可排除；本地建议保留对照）

| 文件 | 说明 | 建议 |
| --- | --- | --- |
| `scene/map_test.tscn` | 离线地图测试场景，挂 `MapTest.gd`，不连服务端，用于逐格对照原版地图 | 本地保留；打包导出时可不选 |
| `script/world/MapTest.gd` | 上面测试场景的脚本 | 同上 |
| `script/world/MapTest.gd.uid` | 对应 UID 元数据 | 同上 |
| `scene/hud_test.tscn` | HUD 离线摆样子测试场景，仅实例化 `hud.tscn` | 本地保留；发布可排除 |

## C. 编辑器 / 导入缓存（可整目录清空，重开工程自动重建）

已被 `.gitignore` 忽略，不属于源码；磁盘空间紧张时可直接删目录，Godot 重新导入即可。

| 路径 | 说明 |
| --- | --- |
| `.godot/editor/` | 编辑器布局、场景折叠状态等缓存 |
| `.godot/exported/` | 编辑器导出中间缓存 |
| `.godot/imported/` | 资源导入后的缓存贴图/音频 |
| `.godot/shader_cache/` | 着色器缓存 |

> 注意：各处的 `*.import` 文件是 Godot 导入元数据，**不要手动删**；`.gitignore` 已忽略，删除后重开工程会重新生成。

## D. 暂未接线的原始音效（保留备用，当前代码未播放）

以下 `.ogg` 已放入 `audio/`，但当前脚本没有对应 `play_sound("...")` 调用；属于原版资源，建议先留着，等对应功能（重生、无拾取提示、NPC 额外台词音）接线时再用。

| 文件 | 状态 |
| --- | --- |
| `audio/revive.ogg` | 未引用（重生音效，重生流程接线时可用） |
| `audio/noloot.ogg` | 未引用（无可拾取提示音） |
| `audio/npctalk.ogg` | 未引用（NPC 台词备选音效，当前用 `npc` / `npc-end`） |

## E. 必须保留，不要误删

- 场景：`scene/login.tscn`、`scene/game.tscn`、`scene/hud.tscn`
- 自动加载：`autoload/` 下 `events / gameManager / audioManager / achievementTracker / networkManager`
- 数据与逻辑：`script/`、`data/`、`sprite/`、`font/`、`addons/`
- 已接线音效：`achievement / chat / chest / death / firefox / heal / hit1 / hit2 / hurt / kill1 / kill2 / loot / npc / npc-end / teleport`
- 配置：`project.godot`、`export_presets.cfg`、`.editorconfig`、`.gitignore`、`icon.svg`
- 文档：`PROGRESS_AND_PLAN.md`、`AUDIT_GAP.md`

## 待确认

- 精灵/物品图里是否有未被 `data/sprites/*.json` 或 `Types.gd` 引用的冗余贴图，需要单独做一轮资源引用扫描后再标记（本轮未覆盖）。

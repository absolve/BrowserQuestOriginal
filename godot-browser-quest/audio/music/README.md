# 背景音乐（BGM）目录

原版 BrowserQuest 仓库未随附受版权保护的背景音乐，需自备 OGG 曲目放入本目录。

文件名必须与地图 `musicAreas` 的 `id` 一一对应（小写、`.ogg`）：

| 文件名        | 区域     |
| ------------- | -------- |
| `village.ogg` | 村庄     |
| `forest.ogg`  | 森林     |
| `cave.ogg`    | 洞穴     |
| `beach.ogg`   | 海滩     |
| `desert.ogg`  | 沙漠     |
| `lavaland.ogg`| 熔岩之地 |
| `boss.ogg`    | BOSS 巢  |

- 曲目需可循环衔接；客户端加载后会自动开启 `loop`。
- 缺文件时对应区域静默停止，不会报错。
- 原版音乐作者：Gyrowolf、Dayjo、Freakified、Camoshark（见 Credits 弹页）。

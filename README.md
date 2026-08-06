# 肉鸽测试（Roguelike Test）

基于忍者动作系统（enemy-ai-test）的程序化生成肉鸽实验项目。当前目标是做出一局 20~40 分钟的完整肉鸽循环：随机生成楼层 → 探索主路径与支线 → 战斗/精英/Boss → 拾取与商店 → 死亡或通关。

> Godot 4.7 / GDScript / GUT 测试框架

---

## 当前功能（M1 ~ M6）

### M1 生成骨架

- 房间模板系统（`RoomTemplate`：类型/尺寸/出入口/出生点/平台/敌人点）
- 代码构建房间几何（地板、墙体、门洞、平台）
- 线性楼层兜底生成

### M2 图生成

- 主路径（起点 → 战斗/精英 → Boss）+ 特殊房/过道房（宝箱/商店/休息/事件为必经过路房；无特殊房时空隙自动补过道房，保证不会掉出世界）
- 楼层参数配置（主线数量、支线概率、支线类型池、重试次数）
- 生成不变量校验：唯一 起点/Boss、全连通、无重叠、无孤立房
- 同种子完全可复现；失败自动重试，超限回退线性楼层
- 调试地图查看器（`M` 键）：房间矩形、类型颜色、连通线

### M3 内容填充

- 敌人池按楼层缩放（1F：Soldier/Kodama；2F：+Lantern/Kasha；3F：Oni/Fumiko/Necromancer）
- 精英房敌人属性放大（HP ×2.5、ATK ×1.5），使用配置副本不污染原资源
- 宝箱房：货币 + HP 药水拾取物（过路房，可继续前进）
- 商店/休息/事件房：E 键交互点
  - 商店：25 货币换 1 瓶 HP 药水
  - 休息：恢复 35 HP
  - 事件：50% 获得 45 货币 / 50% 损失 12 HP
- 敌人死亡掉落货币（含 Boss，第 1/2/3 层每个 10/13/16），货币显示在 HUD
- 保底规则（参考 Slay the Spire）：Boss 前必出宝箱房、每层至少一个休息点、2 层起必出精英

### M4 一局闭环

- Boss 击败后房内生成传送门 → 进入下一层；最后一层触碰传送门胜利
- HP ≤ 0 死亡结算
- 结算界面：死亡 / 胜利 + 楼层信息，`R` 键以新种子重开
- 每局 3 层，HUD 显示 `楼层 1/3`

### M5 平衡调优 + 素材接入

- 自动化试玩机器人实跑 4 局，修复门洞悬空/支线堵路/过道空隙/传送门贴墙/物理重建报错/重开秒死 6 个结构性 Bug
- 根据试玩数据调整经济与难度（商店/休息/事件/敌人掉落）
- 接入 Kenney CC0 素材（Micro Roguelike 图块、金币/宝箱/刀剑图标）

### M6 试玩版打磨（UX/内容）

- 标题画面：游戏名、操作说明、回车/空格开始、Q 退出
- 暂停菜单（Esc）：继续 / 重新开始 / 返回标题 / 退出游戏
- 第 1 层开局教学提示（目标、互动按键、强化神龛说明，6 秒后淡出）
- 结算统计：击杀数、获得货币、强化次数
- 强化神龛：2F+ 宝箱房小概率出现，触碰一次本局攻击 +10%（可叠加，新局重置）

---

## 操作

| 按键 | 功能 |
| --- | --- |
| WASD / 空格 | 移动 / 跳跃 |
| J | 攻击 |
| K / L | 忍术 1 / 2 |
| Shift | 冲刺 |
| E | 互动（商店/休息/事件） |
| I | 背包 |
| Esc | 暂停菜单 |
| M | 调试地图开关 |
| R | 同种子重建 / 结算后重开 |
| N | 跳到下一层（调试） |
| Q | 标题画面退出 |

---

## 运行与测试

```bash
# 打开项目（Windows 编辑器或 WSL）
godot --path . --editor

# 运行主场景（肉鸽关卡）
godot --path .

# 全量 GUT 测试
godot --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=res://test/gut_config.json

# 自动化试玩（无头跑局收集平衡数据）
godot --headless --path . -s res://scenes/rogue/playtest_runner.gd
```

> 注意：本机沙箱中 `/home/kksd` 为只读，Godot 需要写 `user://` 缓存，请在授权模式下运行。

---

## 项目结构

```
scenes/rogue/
├── rogue_test_level.tscn    # 主场景
├── rogue_test_level.gd      # 关卡流程：生成/填充/传送门/结算/重开
├── room_template.gd         # 房间模板资源
├── template_library.gd      # 模板注册表 + 楼层权重抽取
├── level_graph.gd           # 房间图数据结构
├── floor_generator.gd       # 图生成（主路径+支线+保底）
├── floor_gen_config.gd      # 楼层参数
├── floor_validator.gd       # 生成不变量校验
├── room_base.gd             # 代码构建房间几何
├── room_placer.gd           # 按网格摆放房间
├── content_placer.gd        # 敌人/精英/Boss/宝箱/交互点填充
├── item_pickup.gd           # 货币/物品拾取物
├── shrine.gd                # 商店/休息/事件交互点
├── floor_portal.gd          # Boss 传送门
├── run_ui.gd                # 局末结算界面
├── run_manager.gd           # 一局状态（autoload: RogueRun）
├── debug_map_viewer.gd      # 调试地图
├── title_screen.gd/.tscn    # 标题画面
├── pause_menu.gd            # 暂停菜单
├── buff_shrine.gd           # 强化神龛（攻击 +10%）
└── playtest_bot.gd / playtest_runner.gd  # 自动化试玩

test/unit/
├── test_rogue_floor_generator.gd   # M1 线性生成/门洞可通行
├── test_rogue_graph_generation.gd  # M2 图生成边界测试
├── test_rogue_content_m3.gd        # M3 内容/经济测试
├── test_rogue_run_flow_m4.gd       # M4 局末闭环测试
└── test_rogue_ux_m6.gd             # M6 UX/强化房测试
```

---

## 素材

本项目使用 [Kenney](https://kenney.nl) 的 CC0 素材（无需署名，感谢支持）：

- `assets/kenney_microroguelike/colored_tilemap_packed.png` — Micro Roguelike 图块
- `assets/icons/coin_gold.png` — 货币图标（也是项目图标）
- `assets/icons/chest.png` — 宝箱
- `assets/icons/sword.png` — 刀剑

许可证见 `assets/kenney_microroguelike/KENNEY_LICENSE.txt`。

## 自动化试玩记录（2026-08-06）

无头机器人（`playtest_runner.gd`）实际跑局数据：

| 种子 | 模式 | 结果 | 游戏时间 | 击杀 | 货币 |
| --- | --- | --- | --- | --- | --- |
| 111 | 无敌 | 通关 | 599s | 14 | 77 |
| 222 | 无敌 | 通关 | 583s | 20 | 64 |
| 333 | 正常 | 死于第 3 层 | 444s | 16 | 52 |
| 444 | 正常 | 死于第 3 层 | 459s | 15 | 77 |

结论与调整：机器人操作明显低于真人（站桩换血），正常模式仍能稳定到达第 3 层，难度略偏硬；据此把商店降价到 25、休息回复提到 35、事件风险降低到 12、敌人货币掉落提高到 10/13/16（第 1/2/3 层），真人预计可以通关。

试玩还抓出并修复了一批结构性 Bug（详见计划书 M5 进度）：

- 门洞悬空，玩家在地面无法进入下一房
- 支线死路房堵死主路径（改为两侧开门的过路房）
- 主路径空隙无地板，玩家掉出世界（自动补过道房）
- Boss 传送门悬浮/贴墙，玩家碰不到（落地居中）
- 物理 flush 期间重建楼层导致引擎报错（改 call_deferred）
- 死亡后重开不重置 HP，出现 0.05 秒秒死（第 1 层重建时恢复满状态）

## 开发工具

- 自动化试玩（无头，跑 4 局收集平衡数据）：
  `godot --headless --path . -s res://scenes/rogue/playtest_runner.gd`
- 美术审计（窗口模式，真实渲染逐房间截图 + 像素分析 + 机器人试玩场景树审计）：
  `godot --path . -s res://scenes/rogue/art_audit_runner.gd`
  - 3 个种子逐房间截图保存到 `/tmp/rogue_art_shots`，输出唯一色数、品红哨兵色、调色板命中；
  - 随后跑 120 秒机器人试玩，期间每 10 秒做一次场景树审计（Sprite 是否全部挂纹理、有无品红/纯色纹理）；
  - 任一截图颜色过少或含品红即返回非 0 退出码。
- 像素审计单元测试：`test/unit/test_art_pixel_audit.gd`
  （地板/墙/平台/药水/传送门/神社/忍者/怪物纹理非空、无品红、玩家与敌人精灵均已挂载）

## 参考项目

- [Statico's Godot Roguelike Example](https://github.com/statico/godot-roguelike-example) — Godot 4 肉鸽参考（BSP 生成、内容填充、数据驱动）
- [Slay the Spire 地图规则](https://spire-codex.com/mechanics/map-generation) — Boss 前保底宝箱/休息点、精英分布
- [Edgar.Godot](https://godotengine.org/asset-library/asset/3770) — 房间图驱动的程序化生成工具包

## 路线图

- [x] M1 生成骨架
- [x] M2 图生成 + 边界测试
- [x] M3 内容填充 + 经济
- [x] M4 一局闭环
- [x] M5 平衡调优 + 自动化试玩 + 首批素材
- [x] M6 试玩版打磨（标题/暂停/教学/统计/强化房）
- [ ] M7 美术与音频全面接入 + Windows 打包

# Changelog

## [1.1.0] — 2026-06-04

### 新增
- **敌人忍术接口**：EnemyConfig 新增 `ninja_art` / `ninja_arts` 字段，EnemyBase 新增 `use_ninja_art()` / `cancel_ninja_art()` 方法，支持敌人通过 TimelineExecutor 执行 NinjaArt 时间线
- **Boss 阶段忍术**：BossPhaseConfig 新增 `phase_ninja_arts`，BossBase 新增 `_current_ninja_arts`，阶段切换时自动同步忍术列表
- **10 种新敌人配置**：lantern / fumiko / oni / kasha / bombardier / yukionna / kodama / necromancer / shinobi / tengu
- **12 种新忍术配置**：flare / ice_shard / wind_slash / razor_ring / teleport / explosion / healing_aura / summon_decoy / ice_wall / thunder / smoke
- **双圈探测系统**：ChaseRange（索敌圈） + AttackRange（攻击圈），基于 Area2D 信号而非距离计算
- **跳跃 AI**：近战地面敌人支持 RayCast2D 检测墙体/悬崖/玩家高度差，自动跳跃追击。跳跃速度 `v = -sqrt(2*g*h)`
- **NavigationAgent2D 绕障**：浮空敌人使用 NavigationServer 自动绕开平台障碍
- **忍术权重选择**：支持距离感知 + 连续惩罚的加权随机忍术选择
- **Fumiko 骚扰循环**：近距离放烟 → 撤退 3s → 远距离瞬移贴近 → 循环
- **18 个 GUT 测试**：`test_fumiko_behavior.gd` 覆盖权重/撤退/跳跃/双圈/配置
- **监视器**：lantern_monitor / fumiko_monitor / oni_monitor 实时追踪状态/HP/速度/忍术
- **忍术选择器 UI**：`ninja_art_selector.gd` 顶部 HUD，数字键 1-0 切换
- **测试场景重构**：test_level.tscn 替换为 10 新敌 + Tengu Boss 布局，6400px 大地图 + 4 个平台
- **能力列表文档**：`doc/enemies.md` 记录全部敌人属性与行为

### 修复

#### 🔴 Critical
- `_disable_hitbox` / `_legacy_melee` — 在 physics flushing 中直接设置 monitoring/disabled 属性导致崩溃。修复：改用 `set_deferred()`

#### 🟡 High
- `patrol_state.gd` — 进入 Patrol 时只清零 `velocity.x`，浮空敌人 Y 轴速度残留导致无限上升。修复：加 `velocity.y = 0`
- `lantern.tres` — 缺少 `projectile_scene` 引用，远程攻击空转。修复：添加 PackedScene ext_resource
- `oni.tres` / `fumiko.tres` — 缺少 `ninja_arts` 配置，始终使用硬编码近战。修复：添加忍术资源引用

#### 🟢 Medium
- `enemy_base.gd` — `Resource.get()` 不支持 2 个参数（Godot 4 限制），多处调用崩溃。修复：添加 `_res_str()` / `_res_float()` 安全包装
- `ninja_art_selector.gd` — 同上 `Resource.get()` 问题。修复：添加辅助函数
- `_physics_process` — `retreat_timer` 在 Chase 状态外不衰减。修复：移至 EnemyBase 统一处理
- `chase_faces_player` 测试 — 3 帧等待不足导致时序抖动。修复：改为 5 帧

### 重构
- `enemy_chase_state.gd` — 拆分为 `_ground_chase()` / `_floating_chase()` / `_ground_chase` 内嵌跳跃 AI
- `enemy_attack_state.gd` — 拆分为 `_select_ninja_art()` → `_pick_weighted_art()` 加权选择
- `DetectionArea` → `ChaseRange`，新增 `AttackRange` 节点

### 清理
- 删除 `boss_monitor.gd`
- 删除 `generate_test_data.gd` 临时脚本
- 移除 `drop_xp` 字段（enemy_config + editor + 6 个 .tres）
- 移除 `arena_changes` / `phase_rewards`（boss_phase_config）
- 移除 `config.attributes` 不可达代码块（boss_base.gd）
- 移除空 `_physics_process` 覆写（boss_base.gd）
- 修复 43 个 Float/Int 警告
- 修复 18 个孤儿节点泄漏

## [1.0.0] — 2026-06-02

### 新增
- 105 个 GUT 单元测试，覆盖敌人 AI 全部 5 状态、伤害公式、Boss 阶段系统
- 测试文件：`test_enemy_config.gd`、`test_enemy_states.gd`、`test_damage_utils.gd`、`test_boss_phases.gd`
- Soldier 碰撞盒/攻击盒/受击盒调试测试：`test_enemy_debug.gd`
- 头顶名字标签（NameLabel），自动从 EnemyConfig 读取显示名
- 测试用 Autoload 桩（CameraManager、CutsceneManager、MapManager、CutsceneResource）
- `mock_entity.gd` 扩展，支持自定义任意 stat

### 修复

#### 🔴 Critical
- `state_machine.gd` — `_physics_process` 使用 `get_parent()` 返回 AI Node 而非 CharacterBody2D，**导致 `move_and_slide()` 永不执行，敌人完全无法移动**。修复：改用 `owner`

#### 🟡 High
- `enemy_attack_state.gd` — `_ranged_attack()` 先调 `proj.launch()` 后 `add_child()`，导致 projectile 的 `get_tree()` 为 null。修复：交换调用顺序
- `boss_phase_config.gd` — 引用不存在的 `CutsceneResource`，导致编译失败。新增桩文件解决
- `boss_base.gd` — 引用缺失的 `CameraManager`、`CutsceneManager`、`MapManager`。新增 Autoload 桩

#### 🟢 Medium
- 节点结构拍平：`Components/Hurtbox`、`Components/Hitbox`、`Components/DetectionArea`、`Visuals/Sprite2D`、`Visuals/VisualController`、`Visuals/HPLabel` 全部改为 EnemyBase 直子
- Boss 模板缺少 `HPLabel` 节点（@onready 找不到），测试中动态添加
- `atomic_effect_registry.gd` — 删除调试打印后 `else:` 分支变为空块，移除 `else` 行

### 清理
- 移除全部 `[NinjaDebug]` 调试打印（9 个文件）
- 移除 `[Dummy]`、`[GameManager]`、`[TestLevel]`、`[Player]` 调试打印
- `damage_utils.gd` 清理残留死代码

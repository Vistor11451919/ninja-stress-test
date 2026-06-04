# 敌人 AI 进阶模式 — 调研报告

> 收集自 Godot Forum、Steering Behaviors 框架、独立游戏开发日志、相关论文
> 日期：2026-06-04

---

## 一、当前项目状态

| 维度 | 当前能力 | 不足 |
|------|----------|------|
| **状态机** | 6 状态 FSM（Patrol/Chase/Attack/Hurt/Die/Idle） | 线性转换，无子状态 |
| **感知** | ChaseRange + AttackRange 双圈 Area2D | 无视距/听觉/遮挡检测 |
| **移动** | NavigationAgent2D 绕障 + 跳跃 AI + 浮空追踪 | 无预测追随/无回避/无编队 |
| **攻击** | 忍术时间线（硬编码或加权随机） | 无连招/无冷却管理 |
| **智能** | 撤退计时器（Fumiko）| 无侦查/无包抄/无协作 |

---

## 二、推荐进阶模式

### 1. 感知系统 — 让敌人"看见"玩家

目前 Area2D 圆形检测无视墙体，**敌人隔着墙也能"看到"玩家**。

**标准做法：** RayCast2D 视线检测

```
         玩家
        /
  墙   /
███───/────███
 敌人 ← RayCast2D 指向玩家
```

```gdscript
# 在 Chase 状态的 physics_update 中：
var space = enemy.get_world_2d().direct_space_state
var query = PhysicsRayQueryParameters2D.new()
query.from = enemy.global_position
query.to = player.global_position
query.exclude = [enemy.get_rid()]
var result = space.intersect_ray(query)
var can_see_player = result.is_empty() or result.collider.is_in_group("player")
```

**进阶 — 三重视觉锥：**
- **Close（50px）**：圆型，无遮挡检测 → 必定察觉
- **Medium（200px）**：扇形 ±60°，带 RayCast → 有遮挡就丢失
- **Far（400px）**：扇形 ±30°，带 RayCast → 仅正前方

**Last Known Position（LKP）：**
玩家离开视线后，敌人记住最后位置并走过去调查，而不是直接回巡逻。

### 2. 预测追随 — 不再追影子

目前 Chase 是 `move_to(player.global_position)`，追的是玩家**当前**位置。玩家一转向敌人就直直冲过去。

**Pursuit（预测追击）：**

```gdscript
# 预测玩家未来位置
var prediction_time = dist / chase_speed  # 追上所需时间
var future_pos = player.global_position + player.velocity * prediction_time
var dir = (future_pos - enemy.global_position).normalized()
velocity = dir * speed
```

**效果：** 敌人会"抄近路"拦截玩家，而不是跟在屁股后面跑。

### 3. Steering Behaviors — 操控行为

来自 Craig Reynolds 的经典框架，Godot 4 有现成实现：`GDQuest/godot-steering-ai-framework`

| 行为 | 说明 | 适用 |
|------|------|------|
| **Seek** | 直线移向目标 | 基础追击 |
| **Flee** | 直线远离目标 | 撤退 |
| **Pursuit** | 预测目标未来位置后追击 | 智能追击 |
| **Evasion** | 预测后远离 | 智能闪避 |
| **Arrive** | 接近目标时减速 | 精准停位 |
| **Wander** | 随机漫游 | 巡逻 |
| **Obstacle Avoidance** | 绕开障碍物 | Navigation 替代方案 |
| **Hide** | 躲在障碍后 | 狙击手 |
| **Interpose** | 移动到两个实体之间 | 掩护/挡枪 |

**组合使用：**
```gdscript
# 包抄者 = Seek(目标位置偏移) + Separation(避开队友) + Obstacle Avoidance(绕障)
steering = seek * 0.6 + separation * 0.3 + obstacle_avoidance * 0.4
```

### 4. 高级战术模式

#### 包抄（Flanking）
```gdscript
var flank_offset = Vector2(100, 0).rotated(PI * 0.3 * side)  # 30° 偏移
var flank_target = player.global_position + flank_offset
# 移动到 flank_target，同时保持面向玩家
```

#### 包围圈（Encircling）
多个敌人围绕玩家保持等距：
```gdscript
var angle = PI * 2 * index / group_size + Time.get_ticks_msec() * 0.001 * rotation_speed
var circle_pos = player.global_position + Vector2(cos(angle), sin(angle) * 0.5) * radius
```

#### 交替换位（Leapfrog）
A 攻击 → A 撤退 → B 补位攻击 → B 撤退 → C 补位...
```gdscript
# 每个敌人有 attack_timer 和 rest_timer
if attack_timer > 0:    attack()
elif rest_timer > 0:    retreat()
else:                   wait_turn()  # 等自己轮次
```

### 5. Behavior Tree（行为树）

当 FSM 的状态数 > 8 个时，**行为树是更好的选择**。

```
[根] Selector
 ├── [Sequence] 死亡 → 播放死亡动画 → 删除
 ├── [Sequence] 受击 → 闪白 → 击退 → 恢复
 ├── [Sequence] 追击
 │    ├── Condition: 能看见玩家?
 │    ├── Action: Pursuit(预测追击)
 │    └── Condition: 在攻击范围? → Attack
 ├── [Sequence] 调查
 │    ├── Condition: LKP 不空?
 │    ├── Action: MoveTo(LKP)
 │    └── Action: 等待 2s → 清除 LKP
 └── [Sequence] 巡逻
      ├── Action: Wander
      └── Condition: 检测到玩家? → 设置 LKP
```

Godot 行为树插件推荐：
- **Beehave** — Godot 4 原生行为树插件，支持黑板、装饰器、服务节点
- **LimboAI** — 另一个行为树 + 状态机混合插件

### 6. 编队与群体 AI

> 来源：GDQuest Steering AI Framework + 战术游戏分析

| 模式 | 权重配比 | 效果 |
|------|----------|------|
| 围攻 | Seek(目标) 0.5 + Separation 0.3 + Obstacle Avoidance 0.2 | 从不同方向包围玩家 |
| 队列前进 | Seek(路径点) 0.4 + Alignment 0.3 + Cohesion 0.2 + Separation 0.1 | 士兵列队推进 |
| 散兵线 | Seek(目标) 0.3 + Separation 0.5 + Wander 0.2 | 松散包围，防 AOE |
| 护卫 | Interpose(保护目标) 0.6 + Separation 0.3 + Obstacle Avoidance 0.1 | 站在玩家和受保护对象之间 |

---

## 三、Godot 4 实现路线图

### 短期（明天可做）

1. **视线检测** — Chase 状态加 RayCast2D 到玩家，隔墙不追击
2. **预测追击** — Pursuit 算法替换直线 Chase
3. **每个敌人独特行为脚本** — 不再所有敌人共用同一 Chase/Attack

### 中期（本周）

4. **Steering Behaviors** — 引入 GDQuest 框架或自建 Seek/Flee/Pursuit/Arrive
5. **LKP 系统** — 玩家脱离视线后调查最后位置
6. **Boss 行为树** — Tengu 改用 Behavior Tree（Beehave 插件）

### 长期（下月）

7. **群体战术** — 包围/换位/编队推进
8. **听觉感知** — 脚步声/枪声触发敌人警觉
9. **每个敌人独立 FSM 变体** — 通过继承 EnemyBase 覆写特定状态

---

## 四、推荐资源

| 资源 | 链接 |
|------|------|
| GDQuest Steering AI Framework | [GitHub](https://github.com/GDQuest/godot-steering-ai-framework) |
| Steering Behaviors 演示 (Godot 4) | [GitHub: konbel/steering-behaviors-godot-4](https://github.com/konbel/steering-behaviors-godot-4) |
| Beehave 行为树插件 | Godot Asset Library |
| LimboAI 行为树插件 | Godot Asset Library |
| 行为树论文 (Metroidvania) | [Cursed World AI](http://abdimasku.lppm.dinus.ac.id/index.php/technocreative/article/download/2929/659) |
| 独立游戏 AI 开发日志 | [The Siege and the Sandfox](https://www.indiedb.com/games/the-siege-and-the-sandfox/tutorials/ai-progression) |
| 2D FSM 示例 | [GitHub: adamfk/game-fsm-examples](https://github.com/adamfk/game-fsm-examples) |
| Godot 4 敌人 AI 课程 | [Cursa](https://cursa.app/en/page/enemies-hazards-and-simple-ai-patterns-for-2d-platformers) |

---

## 五、优先级建议

```
紧急         高               中              低
────────────────────────────────────────────────────
视线检测     预测追击(Pursuit)   Steering框架    群体战术
ai_archetype  LKP系统            Boss行为树      听觉感知
             Fumiko循环完善     包抄(Flanking)   编队推进
```

**短期切入点：** 视线检测 + Pursuit，这两项代码量小，但对"敌人看起来很聪明"的提升最大。

---

## 六、最终决策 — Config 驱动，不写独有脚本

经过评估，**每个敌人写独有脚本的方案被否决**，原因：

- 10 个敌人 = 10 套 Chase/Attack 实现 → 工作量极大
- tools（enemy_editor / ninja_art_timeline_editor）只能编辑数值，动不了脚本 → **tools 作废**
- 新增一个敌人 = 写脚本 + 写测试 = 半天

**采用方案：Config 驱动 + 共享状态内 match 分支**

### EnemyConfig 新增字段

```gdscript
## 行为模板: patrol | rusher | ranged | floater | tank | caster | harasser
@export var ai_archetype: String = "patrol"
```

`enemy_editor` 的数据模型中已有此字段（`_def_enemy()` 含 `"ai_archetype"`），只需同步到 Godot 导出。

### Chase 状态按模板分支

```gdscript
func _ground_chase(enemy, target, delta, atk, detect):
    match enemy.config.ai_archetype:
        "rusher":    _chase_rusher(enemy, target, delta, atk)
        "ranged":    _chase_ranged(enemy, target, delta, atk)
        "tank":      _chase_tank(enemy, target, delta, atk)
        "caster":    _chase_caster(enemy, target, delta, atk)
        "harasser":  _chase_harasser(enemy, target, delta, atk)
        _:           _chase_default(enemy, target, delta, atk)  # patrol
```

每个子方法 10-15 行，抽取自现有代码。

### 行为模板对照

| 模板 | 对应敌人 | 行为 |
|------|----------|------|
| `patrol` | Soldier、Kodama | 默认：路点巡逻 → 追击 → 近战 |
| `rusher` | Shinobi、Kasha | 高速预测追击，不后退 |
| `ranged` | Archer、Yukionna | 保持 optimal range |
| `floater` | Lantern | 浮空悬停头顶（已有，gravity==0） |
| `tank` | Oni、Heavy | 慢速推进 + 跳跃 AI |
| `caster` | Necromancer、Bombardier | 站桩施法，近身后退 |
| `harasser` | Fumiko | 骚扰循环：贴近→烟雾→撤退→瞬移 |

### 改动清单

| 文件 | 改动 |
|------|------|
| `scripts/enemy_config.gd` | +1 行 `@export var ai_archetype: String = "patrol"` |
| `enemy_chase_state.gd` | `_ground_chase()` → match 分发 → 提取 7 个子函数 |
| 6+ 个 .tres 文件 | +1 行 `ai_archetype = "..."` |
| `tools/enemy_editor/editor.py` | 同步导出 `ai_archetype` 字段 |
| `tools/enemy_editor/tres_exporter.py` | 同上 |

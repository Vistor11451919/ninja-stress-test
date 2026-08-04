# Enemy AI Test

Godot 4.7 敌人 AI 系统单元测试项目。

## 项目结构

```
enemy-ai-test/
├── autoloads/          # 全局单例（EventBus、WorldManager、CameraManager 等）
├── data/enemies/       # 15 种敌人 + 3 个 Boss 阶段配置资源
├── scenes/
│   ├── common/         # 通用组件（StateMachine、State、VisualController）
│   ├── enemies/        # 敌人实体 + 6 状态 + Boss 系统
│   ├── player/         # 玩家实体（测试用手操角色）
│   └── test/           # 测试关卡
├── scripts/            # 非节点类（EnemyBase、DamageUtils、Hitbox/Hurtbox 等）
├── test/
│   ├── unit/           # 单元测试
│   ├── integration/    # 集成测试（测试关卡出生/掉落回归）
│   └── gut_config.json # GUT 测试框架配置
└── addons/gut/         # GUT 测试插件
```

## 测试

```bash
# 运行全部测试
godot --path . --headless -s addons/gut/gut_cmdln.gd -gconfig=res://test/gut_config.json
```

### 测试覆盖

当前全量 **191 个测试**，覆盖：

- 敌人 Patrol/Chase/Attack/Hurt/Die 五状态与转换、撤退、远程攻击
- Boss 阶段初始化、阈值转换、忍术配置、幂等初始化
- 玩家 HP 结算、死亡路径、盾牌减伤
- DataManager 实体归属、背包 use_item 效果、忍术选择器换装
- 伤害公式/暴击/元素抗性、投射物、时间线 scene 配置
- 测试关卡出生点与掉落回归（integration）

## 敌人类型

测试关卡共 10 个敌人/Boss：Lantern、Kodama、Necromancer、Bombardier、Yukionna、Kasha、Fumiko、Shinobi、Oni、Tengu；另有 Soldier/Ninja/Heavy/Archer/Floater 等配置用于单元测试。

## 状态机

敌人 5 状态 FSM：

```
Patrol ──→ Chase ──→ Attack
  ↑          │          │
  │          ↓          ↓
  └──←── Patrol ←── Chase ←──
                ↑
                │
             Hurt → (stun → Chase/Patrol)
               │
               ↓
              Die
```

## 运行测试关卡

用 Godot 编辑器打开项目，运行 `scenes/test/test_level.tscn`：

- WASD 移动
- J 攻击
- K 手里剑（忍术）
- L 回血
- Shift 行走

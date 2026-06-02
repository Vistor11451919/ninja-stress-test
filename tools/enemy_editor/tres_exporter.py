"""
.tres 导出器 — 将敌人 JSON 数据导出为 Godot .tres 格式
与 data/enemies/soldier.tres 格式完全兼容
"""


def export_enemy(enemy: dict) -> str:
    """导出单个敌人的 .tres 文件内容"""
    e = _escape
    lines = [
        '[gd_resource type="Resource" load_steps=2 format=3]',
        '',
        '[ext_resource type="Script" path="res://scripts/enemy_config.gd" id="1"]',
        '',
        '[resource]',
        'script = ExtResource("1")',
        f'enemy_id = "{e(enemy["enemy_id"])}"',
        f'display_name = "{e(enemy["display_name"])}"',
    ]

    # 基础属性
    _add_float(lines, "max_hp", enemy, 50.0)
    _add_float(lines, "attack", enemy, 10.0)
    _add_float(lines, "defense", enemy, 5.0)
    _add_float(lines, "gravity", enemy, 980.0)

    # 攻击配置
    _add_bool(lines, "ranged", enemy, False)
    _add_float(lines, "detection_radius", enemy, 200.0)
    _add_float(lines, "attack_radius", enemy, 40.0)
    _add_float(lines, "attack_cooldown", enemy, 1.5)
    if enemy.get("projectile_scene"):
        lines.append(f'projectile_scene = SubResource("{e(enemy["projectile_scene"])}")')
    _add_float(lines, "projectile_speed", enemy, 300.0)
    formula = enemy.get("damage_formula_id", "default")
    if formula != "default":
        lines.append(f'damage_formula_id = "{e(formula)}"')

    # 巡逻/移动
    patrol_points = enemy.get("patrol_points", [])
    if patrol_points:
        pts = ", ".join(f'Vector2({p["x"]}, {p["y"]})' for p in patrol_points)
        lines.append(f"patrol_points = Array[Vector2]([{pts}])")
    _add_float(lines, "patrol_pause", enemy, 1.0)
    _add_float(lines, "patrol_speed", enemy, 60.0)
    _add_float(lines, "chase_speed", enemy, 100.0)

    # 受击/死亡
    _add_float(lines, "invulnerability_time", enemy, 0.3)
    _add_float(lines, "death_delay", enemy, 0.5)

    # 外观
    color = enemy.get("placeholder_color", {})
    if color:
        lines.append(f'placeholder_color = Color({color.get("r", 0.5)}, {color.get("g", 0.5)}, {color.get("b", 0.5)})')
    _add_int(lines, "drop_xp", enemy, 10)
    _add_vec2(lines, "sprite_scale", enemy, 1.0, 1.0)
    _add_vec2(lines, "sprite_offset", enemy, 0.0, 0.0)

    # 碰撞
    _add_vec2(lines, "collision_size", enemy, 24, 40)
    _add_vec2(lines, "hurtbox_size", enemy, 28, 44)

    return '\n'.join(lines)


def _add_float(lines: list, key: str, data: dict, default: float):
    val = data.get(key, default)
    if val != default or key in data:
        lines.append(f'{key} = {float(val)}')


def _add_int(lines: list, key: str, data: dict, default: int):
    val = data.get(key, default)
    if val != default or key in data:
        lines.append(f'{key} = {int(val)}')


def _add_bool(lines: list, key: str, data: dict, default: bool):
    val = data.get(key, default)
    if val != default or key in data:
        lines.append(f'{key} = {"true" if val else "false"}')


def _add_vec2(lines: list, key: str, data: dict, dx: float, dy: float):
    raw = data.get(key)
    if raw is None:
        return
    if isinstance(raw, dict):
        x = raw.get("x", dx)
        y = raw.get("y", dy)
    elif isinstance(raw, (list, tuple)):
        x, y = raw[0], raw[1]
    else:
        x, y = dx, dy
    lines.append(f'{key} = Vector2({float(x)}, {float(y)})')


def _escape(s: str) -> str:
    return s.replace('\\', '\\\\').replace('"', '\\"')

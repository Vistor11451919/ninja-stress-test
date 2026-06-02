"""
.tres 导出器 — 将编辑器 JSON 数据导出为 Godot .tres 格式
"""

def export_ninja_art(art: dict) -> str:
    """导出单个忍术的 .tres 文件内容"""
    e = _escape
    lines = [
        '[gd_resource type="Resource" load_steps=2 format=3]',
        '',
        '[ext_resource type="Script" path="res://scripts/ninja_art.gd" id="1"]',
        '',
        '[resource]',
        'script = ExtResource("1")',
        f'art_id = "{e(art["art_id"])}"',
        f'art_name = "{e(art["art_name"])}"',
        f'element = {art.get("element", 0)}',
        f'category = {art.get("category", 0)}',
        f'tier = {art.get("tier", 1)}',
        f'cooldown = {art.get("cooldown", 1.0)}',
        f'chakra_cost = {art.get("chakra_cost", 10)}',
        f'cast_animation = "{e(art.get("cast_animation", "ninja_art_cast"))}"',
        f'cast_time = {art.get("cast_time", 0.0)}',
    ]
    hit_fx = art.get("hit_effect_scene", "")
    if hit_fx:
        lines.append(f'hit_effect_scene = "{e(hit_fx)}"')
    conditions = art.get("conditions", {})
    if conditions:
        lines.append(f'conditions = {{{_format_dict(conditions)}}}')
    lines.append('data_packet = {')
    lines.append(f'"timeline": "res://data/ninja_arts/timelines/{e(art["art_id"])}_timeline.tres"')
    lines.append('}')
    return '\n'.join(lines)


def export_timeline(art: dict) -> str:
    """导出单个忍术时间线的 .tres 文件内容"""
    e = _escape
    timeline = art.get("timeline", {})
    steps = timeline.get("steps", [])
    art_id = art["art_id"]

    lines = [
        '[gd_resource type="Resource" load_steps=2 format=3]',
        '',
        '[ext_resource type="Script" path="res://scripts/ninja_art_timeline.gd" id="1"]',
        '',
        '[resource]',
        'script = ExtResource("1")',
        f'timeline_id = "{e(timeline.get("timeline_id", art_id))}"',
        f'can_cancel = {"true" if timeline.get("can_cancel", True) else "false"}',
        f'total_channel_time = {_calc_total_time(steps)}',
    ]

    if steps:
        step_strs = []
        for step in steps:
            parts = [
                f'"effect_id": "{e(step.get("effect_id", ""))}"',
                f'"delay": {step.get("delay", 0.0)}',
            ]
            desc = step.get("description", "")
            if desc:
                parts.append(f'"description": "{e(desc)}"')
            vfx = step.get("vfx_scene", "")
            if vfx:
                parts.append(f'"vfx_scene": "{e(vfx)}"')
            sid = step.get("sound_id", "")
            if sid:
                parts.append(f'"sound_id": "{e(sid)}"')
            params = step.get("params", {})
            if params:
                parts.append(f'"params": {{{_format_dict(params)}}}')
            step_strs.append("{" + ", ".join(parts) + "}")
        lines.append("steps = [" + ", ".join(step_strs) + "]")

    return '\n'.join(lines)


def _calc_total_time(steps: list) -> float:
    return sum(s.get("delay", 0.0) for s in steps)


def _escape(s: str) -> str:
    return s.replace('\\', '\\\\').replace('"', '\\"')


def _format_dict(d: dict) -> str:
    """将 Python dict 格式化为 Godot 字典字符串"""
    parts = []
    for k, v in d.items():
        parts.append(f'"{k}": {_format_value(v)}')
    return ", ".join(parts)


def _format_value(v):
    # 注意: bool 检查必须 在 int 之前 — 因为 Python 中 bool 是 int 的子类
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        return f"{v}"
    if isinstance(v, (list, tuple)):
        items = ", ".join(_format_value(x) for x in v)
        return "[" + items + "]"
    return f'"{_escape(str(v))}"'

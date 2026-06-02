#!/usr/bin/env python3
"""
敌人可视化编辑器 — 给策划用的敌人配置工具
导出为 Godot 4 .tres 文件，与 EnemyConfig 完全兼容
"""

import json
import os
import tkinter as tk
from tkinter import ttk, messagebox, colorchooser, filedialog
from tres_exporter import export_enemy

# ── 路径 ──
_TOOL_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_FILE = os.path.join(_TOOL_DIR, "enemies.json")
EXPORT_DIR = os.path.abspath(os.path.join(_TOOL_DIR, "../../data/enemies"))

# ── 配色 ──
LIGHT = {
    "bg": "#ffffff", "fg": "#000000",
    "panel": "#f0f0f0", "panel_fg": "#000000",
    "entry": "#ffffff", "entry_fg": "#000000",
    "select": "#cce5ff",
    "text_bg": "#f5f5f5", "text_fg": "#000000",
    "canvas_bg": "white",
}
DARK = {
    "bg": "#1a1a1a", "fg": "#e0e0e0",
    "panel": "#2a2a2a", "panel_fg": "#e0e0e0",
    "entry": "#3a3a3a", "entry_fg": "#ffffff",
    "select": "#4a6a9a",
    "text_bg": "#2a2a2a", "text_fg": "#e0e0e0",
    "canvas_bg": "#2a2a2a",
}

# ── 枚举 ──
ARCHETYPES = [
    ("patrol", "巡逻兵 Patrol"),
    ("rusher", "突击兵 Rusher"),
    ("ranged", "射手 Ranged"),
    ("floater", "浮游 Floater"),
    ("tank", "重装 Tank"),
    ("boss", "Boss"),
]
ATTACK_TYPES = [
    ("melee", "近战 Melee"),
    ("ranged", "远程 Ranged"),
    ("aoe", "AOE 范围"),
    ("mixed", "混合 Mixed"),
]
SKILL_OPTIONS = [
    ("none", "无"),
    ("spawn_ring", "弹幕 spawn_ring"),
    ("summon", "召唤 summon"),
    ("charge", "冲锋 charge"),
    ("self_destruct", "自爆 self_destruct"),
]
FORMULA_OPTIONS = [
    ("default", "默认 Default"),
    ("linear", "线性 Linear"),
    ("percent_reduction", "百分比 Percent"),
]
TRIGGER_OPTIONS = [
    ("timer", "计时器"),
    ("health_threshold", "血量阈值"),
]


# ====================================================================
#  数据管理
# ====================================================================

class EnemyData:
    def __init__(self):
        self.enemies = []
        self.load()

    def load(self):
        if os.path.exists(DATA_FILE):
            with open(DATA_FILE, "r", encoding="utf-8") as f:
                self.enemies = json.load(f)
        else:
            self._seed_defaults()
            self.save()

    def save(self):
        os.makedirs(os.path.dirname(DATA_FILE), exist_ok=True)
        with open(DATA_FILE, "w", encoding="utf-8") as f:
            json.dump(self.enemies, f, ensure_ascii=False, indent=2)

    def _seed_defaults(self):
        self.enemies = [_make(e) for e in ["soldier", "ninja", "archer", "heavy", "floater"]]

    def get_index(self, enemy_id):
        for i, e in enumerate(self.enemies):
            if e["enemy_id"] == enemy_id:
                return i
        return -1

    def add(self, template=None):
        if template:
            e = json.loads(json.dumps(template))
            e["enemy_id"] = _unique_id(self.enemies, e["enemy_id"] + "_copy")
            e["display_name"] += " (复制)"
        else:
            e = _default()
            e["enemy_id"] = _unique_id(self.enemies, "new_enemy")
            e["display_name"] = "新敌人"
        self.enemies.append(e)
        self.save()
        return e

    def delete(self, enemy_id):
        idx = self.get_index(enemy_id)
        if idx >= 0:
            self.enemies.pop(idx)
            self.save()

    def update(self, enemy_id, data):
        idx = self.get_index(enemy_id)
        if idx >= 0:
            self.enemies[idx] = data
            self.save()


# ====================================================================
#  数据工厂
# ====================================================================

def _default():
    return {
        "enemy_id": "new_enemy", "display_name": "新敌人",
        "max_hp": 50.0, "attack": 10.0, "defense": 5.0,
        "gravity": 980.0, "ranged": False,
        "detection_radius": 200.0, "attack_radius": 40.0, "attack_cooldown": 1.5,
        "projectile_scene": "", "projectile_speed": 300.0,
        "damage_formula_id": "default",
        "patrol_points": [], "patrol_pause": 1.0,
        "patrol_speed": 60.0, "chase_speed": 100.0,
        "invulnerability_time": 0.3, "death_delay": 0.5,
        "placeholder_color": {"r": 0.5, "g": 0.5, "b": 0.5},
        "drop_xp": 10,
        "sprite_scale": {"x": 1.0, "y": 1.0},
        "sprite_offset": {"x": 0.0, "y": 0.0},
        "collision_size": {"x": 24, "y": 40},
        "hurtbox_size": {"x": 28, "y": 44},
        "ai_archetype": "patrol", "attack_type": "melee",
        "special_ability": "none", "special_ability_cooldown": 5.0,
        "special_ability_trigger": "timer", "special_ability_hp_threshold": 0.3,
        "preferred_range_min": 0.0, "preferred_range_max": 0.0, "aerial": False,
    }

def _make(kind):
    e = _default()
    db = {
        "soldier": ("soldier", "Soldier", 60, 8, 5, "patrol", "melee",
                    200, 42, 1.5, [( -80, 0), (80, 0)], 40, 80, "none", 10,
                    (0.5, 0.5, 0.5), (24, 40), (28, 44)),
        "ninja": ("ninja", "Ninja", 40, 15, 2, "rusher", "melee",
                  280, 38, 1.0, [], 60, 140, "spawn_ring", 20,
                  (0.2, 0.3, 0.8), (20, 38), (24, 42)),
        "archer": ("archer", "Archer", 35, 12, 2, "ranged", "ranged",
                   300, 220, 2.0, [], 0, 60, "none", 15,
                   (0.1, 0.6, 0.2), (20, 36), (24, 40)),
        "heavy": ("heavy", "Heavy", 200, 20, 15, "tank", "melee",
                  180, 52, 2.5, [], 0, 50, "charge", 30,
                  (0.4, 0.2, 0.2), (36, 56), (40, 60)),
        "floater": ("floater", "Floater", 30, 8, 3, "floater", "ranged",
                    250, 160, 2.5, [], 0, 70, "spawn_ring", 12,
                    (0.5, 0.1, 0.6), (20, 20), (24, 24)),
    }
    if kind not in db:
        return e
    d = db[kind]
    e.update({
        "enemy_id": d[0], "display_name": d[1],
        "max_hp": d[2], "attack": d[3], "defense": d[4],
        "ai_archetype": d[5], "attack_type": d[6],
        "detection_radius": d[7], "attack_radius": d[8],
        "attack_cooldown": d[9],
        "patrol_points": [{"x": p[0], "y": p[1]} for p in d[10]] if d[10] else [],
        "patrol_speed": d[11], "chase_speed": d[12],
        "special_ability": d[13], "drop_xp": d[14],
        "placeholder_color": {"r": d[15][0], "g": d[15][1], "b": d[15][2]},
        "collision_size": {"x": d[16][0], "y": d[16][1]},
        "hurtbox_size": {"x": d[17][0], "y": d[17][1]},
    })
    if kind == "archer":
        e["ranged"] = True
        e["preferred_range_min"], e["preferred_range_max"] = 100, 200
    if kind == "floater":
        e["gravity"] = 0
        e["aerial"] = True
        e["ranged"] = True
    return e


def _unique_id(enemies, base):
    existing = {e["enemy_id"] for e in enemies}
    if base not in existing:
        return base
    i = 1
    while f"{base}_{i}" in existing:
        i += 1
    return f"{base}_{i}"


# ====================================================================
#  编辑器 UI
# ====================================================================

class EnemyEditor:
    def __init__(self):
        self.data = EnemyData()
        self.current_id = None
        self._dark_mode = False
        self._colors = dict(LIGHT)

        self.root = tk.Tk()
        self.root.title("敌人编辑器 — Enemy AI Config Tool")
        self.root.geometry("1100x700")
        self.root.minsize(900, 550)

        self._build_menu()
        self._build_ui()
        self._apply_theme()
        self._refresh_list()
        if self.data.enemies:
            self._select(self.data.enemies[0]["enemy_id"])

    def run(self):
        self.root.mainloop()

    # ── 主题 ──

    def _toggle_theme(self):
        self._dark_mode = not self._dark_mode
        self._colors = dict(DARK if self._dark_mode else LIGHT)
        self._apply_theme()

    def _apply_theme(self):
        c = self._colors
        bg, fg = c["bg"], c["fg"]

        # ttk 样式
        style = ttk.Style()
        style.theme_use("clam")
        style.configure(".", background=bg, foreground=fg, fieldbackground=c["entry"])
        style.configure("TLabel", background=bg, foreground=fg)
        style.configure("TFrame", background=bg)
        style.configure("TLabelframe", background=bg, foreground=fg)
        style.configure("TLabelframe.Label", background=bg, foreground=fg)
        style.configure("TEntry", fieldbackground=c["entry"], foreground=c["entry_fg"],
                         insertcolor=c["entry_fg"])
        style.configure("TCombobox", fieldbackground=c["entry"], foreground=c["entry_fg"],
                         arrowcolor=fg)
        style.map("TCombobox", fieldbackground=[("readonly", c["entry"])])
        style.configure("TButton", background=c["panel"], foreground=fg)
        style.map("TButton", background=[("active", c["select"])])
        style.configure("TPanedWindow", background=bg)
        style.configure("TSeparator", background=bg)
        style.configure("Horizontal.TScrollbar", background=c["panel"], troughcolor=c["bg"])

        # 根窗口
        self.root.configure(bg=bg)

        # 列表
        if hasattr(self, "listbox"):
            self.listbox.configure(bg=c["panel"], fg=fg,
                                    selectbackground=c["select"], selectforeground=fg)

        # 编辑面板画布
        if hasattr(self, "edit_canvas"):
            self.edit_canvas.configure(bg=c["canvas_bg"])

        # 摘要
        if hasattr(self, "summary_text"):
            self.summary_text.configure(bg=c["text_bg"], fg=c["text_fg"],
                                         insertbackground=fg)

        # 颜色选择器按钮
        if hasattr(self, "_color_canvas"):
            pass  # 保留颜色

    # ── 菜单 ──

    def _build_menu(self):
        bar = tk.Menu(self.root)
        fm = tk.Menu(bar, tearoff=0)
        fm.add_command(label="从 Godot 导入...", command=self._import_from_godot)
        fm.add_separator()
        fm.add_command(label="退出", command=self.root.quit)
        bar.add_cascade(label="文件", menu=fm)

        em = tk.Menu(bar, tearoff=0)
        em.add_command(label="导出当前", command=self._export_current)
        em.add_command(label="导出全部到 Godot", command=self._export_all)
        bar.add_cascade(label="导出", menu=em)

        vm = tk.Menu(bar, tearoff=0)
        vm.add_command(label="切换深色模式", command=self._toggle_theme)
        bar.add_cascade(label="视图", menu=vm)

        hm = tk.Menu(bar, tearoff=0)
        hm.add_command(label="关于", command=lambda: messagebox.showinfo("关于",
                        "敌人编辑器 v1.0\n\n用于 Godot 4 EnemyConfig 可视化编辑\n导出 .tres → data/enemies/"))
        bar.add_cascade(label="帮助", menu=hm)
        self.root.config(menu=bar)

    # ── UI 构建 ──

    def _build_ui(self):
        paned = ttk.PanedWindow(self.root, orient=tk.HORIZONTAL)
        paned.pack(fill=tk.BOTH, expand=True, padx=4, pady=4)

        left = ttk.Frame(paned, width=200)
        self._build_list_panel(left)
        paned.add(left, weight=0)

        center = ttk.Frame(paned)
        self._build_edit_panel(center)
        paned.add(center, weight=1)

        right = ttk.Frame(paned, width=220)
        self._build_summary_panel(right)
        paned.add(right, weight=0)

    def _build_list_panel(self, parent):
        ttk.Label(parent, text="敌人列表", font=("", 11, "bold")).pack(pady=(4, 2))
        frame = ttk.Frame(parent)
        frame.pack(fill=tk.BOTH, expand=True, padx=2)

        self.listbox = tk.Listbox(frame, font=("", 10))
        scroll = ttk.Scrollbar(frame, orient=tk.VERTICAL, command=self.listbox.yview)
        self.listbox.config(yscrollcommand=scroll.set)
        self.listbox.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        scroll.pack(side=tk.RIGHT, fill=tk.Y)
        self.listbox.bind("<<ListboxSelect>>", self._on_list_select)

        btnf = ttk.Frame(parent)
        btnf.pack(fill=tk.X, padx=2, pady=4)
        ttk.Button(btnf, text="＋ 新建", command=self._add_enemy).pack(side=tk.LEFT, fill=tk.X, expand=True)
        ttk.Button(btnf, text="复制", command=self._duplicate_enemy).pack(side=tk.LEFT, fill=tk.X, expand=True)
        ttk.Button(btnf, text="－ 删除", command=self._delete_enemy).pack(side=tk.LEFT, fill=tk.X, expand=True)

    def _build_edit_panel(self, parent):
        canvas = tk.Canvas(parent)
        self.edit_canvas = canvas
        scroll = ttk.Scrollbar(parent, orient=tk.VERTICAL, command=canvas.yview)
        self.edit_frame = ttk.Frame(canvas)

        self.edit_frame.bind("<Configure>", lambda e: canvas.configure(scrollregion=canvas.bbox("all")))
        canvas.create_window((0, 0), window=self.edit_frame, anchor="nw")
        canvas.configure(yscrollcommand=scroll.set)
        canvas.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        scroll.pack(side=tk.RIGHT, fill=tk.Y)

        def _on_mousewheel(event):
            canvas.yview_scroll(int(-1 * (event.delta / 120)), "units")
        canvas.bind_all("<MouseWheel>", _on_mousewheel)

        self._sections = {}
        self._build_section("basic", "基础属性", [
            ("display_name", "名称", "entry"),
            ("enemy_id", "ID", "entry"),
            ("max_hp", "HP", "float"),
            ("attack", "攻击", "float"),
            ("defense", "防御", "float"),
        ])
        self._build_section("movement", "移动配置", [
            ("gravity", "重力 (0 = 浮空)", "float"),
            ("detection_radius", "检测范围 (px)", "float"),
            ("chase_speed", "追击速度", "float"),
            ("patrol_speed", "巡逻速度", "float"),
            ("patrol_pause", "路点等待 (秒)", "float"),
        ])
        self._build_section("attack", "攻击配置", [
            ("attack_type", "攻击类型", "combo_attack"),
            ("attack_radius", "攻击范围 (px)", "float"),
            ("attack_cooldown", "攻击冷却 (秒)", "float"),
            ("damage_formula_id", "伤害公式", "combo_formula"),
            ("preferred_range_min", "保持最小距离", "float"),
            ("preferred_range_max", "保持最大距离", "float"),
        ])
        self._build_section("skill", "特殊技能", [
            ("special_ability", "技能", "combo_skill"),
            ("special_ability_cooldown", "技能冷却 (秒)", "float"),
            ("special_ability_trigger", "触发方式", "combo_trigger"),
            ("special_ability_hp_threshold", "血量阈值", "float"),
        ])
        self._build_section("visual", "碰撞 / 视觉", [
            ("collision_size_x", "碰撞盒 宽", "float"),
            ("collision_size_y", "碰撞盒 高", "float"),
            ("hurtbox_size_x", "受击盒 宽", "float"),
            ("hurtbox_size_y", "受击盒 高", "float"),
            ("placeholder_color", "占位颜色", "color"),
            ("drop_xp", "掉落 XP", "int"),
        ])

    def _build_section(self, name, title, fields):
        frame = ttk.LabelFrame(self.edit_frame, text=title, padding=8)
        frame.pack(fill=tk.X, padx=8, pady=4)
        widgets = {}
        for i, (key, label, kind) in enumerate(fields):
            ttk.Label(frame, text=label).grid(row=i, column=0, sticky="w", padx=(4, 8), pady=2)
            if kind == "entry":
                w = ttk.Entry(frame, width=30)
                w.grid(row=i, column=1, columnspan=2, sticky="ew", pady=2)
            elif kind in ("float", "int"):
                w = ttk.Entry(frame, width=12)
                w.grid(row=i, column=1, sticky="w", pady=2)
            elif kind == "combo_attack":
                w = ttk.Combobox(frame, values=[v for _, v in ATTACK_TYPES], width=25, state="readonly")
                w.grid(row=i, column=1, columnspan=2, sticky="w", pady=2)
            elif kind == "combo_formula":
                w = ttk.Combobox(frame, values=[v for _, v in FORMULA_OPTIONS], width=25, state="readonly")
                w.grid(row=i, column=1, columnspan=2, sticky="w", pady=2)
            elif kind == "combo_skill":
                w = ttk.Combobox(frame, values=[v for _, v in SKILL_OPTIONS], width=25, state="readonly")
                w.grid(row=i, column=1, columnspan=2, sticky="w", pady=2)
            elif kind == "combo_trigger":
                w = ttk.Combobox(frame, values=[v for _, v in TRIGGER_OPTIONS], width=25, state="readonly")
                w.grid(row=i, column=1, columnspan=2, sticky="w", pady=2)
            elif kind == "color":
                w = self._build_color_picker(frame, i)
            else:
                w = ttk.Label(frame, text="?")
                w.grid(row=i, column=1, sticky="w", pady=2)
            widgets[key] = w
        frame.columnconfigure(1, weight=1)
        self._sections[name] = {"frame": frame, "widgets": widgets}
        for key, w in widgets.items():
            if isinstance(w, ttk.Entry):
                w.bind("<KeyRelease>", lambda e, k=key: self._on_edit())
            elif isinstance(w, ttk.Combobox):
                w.bind("<<ComboboxSelected>>", lambda e, k=key: self._on_edit())

    def _build_color_picker(self, parent, row):
        cf = ttk.Frame(parent)
        cf.grid(row=row, column=1, columnspan=2, sticky="w", pady=2)
        cw = tk.Canvas(cf, width=24, height=24, highlightthickness=1,
                       highlightbackground="#888", bg="#808080")
        cw.pack(side=tk.LEFT)
        cw._color = (0.5, 0.5, 0.5)
        lbl = ttk.Label(cf, text="点击选择")
        lbl.pack(side=tk.LEFT, padx=4)
        cw._label = lbl
        self._color_canvas = cw
        def _pick(ev, can=cw, lb=lbl):
            c = colorchooser.askcolor(title="选择颜色",
                  initialcolor=(can._color[0]*255, can._color[1]*255, can._color[2]*255))
            if c and c[0]:
                r, g, b = c[0][0]/255, c[0][1]/255, c[0][2]/255
                can._color = (r, g, b)
                can.configure(bg=_rgb_hex(r, g, b))
                lb.config(text=f"({r:.2f}, {g:.2f}, {b:.2f})")
                self._on_edit()
        cw.bind("<Button-1>", _pick)
        return cw

    def _build_summary_panel(self, parent):
        ttk.Label(parent, text="预览 / 摘要", font=("", 11, "bold")).pack(pady=(4, 2))
        self.summary_text = tk.Text(parent, font=("Consolas", 9), wrap=tk.WORD,
                                     state=tk.DISABLED, padx=4, pady=4)
        self.summary_text.pack(fill=tk.BOTH, expand=True, padx=2)

    # ── 列表 ──

    def _refresh_list(self):
        self.listbox.delete(0, tk.END)
        icon = {"patrol": "🛡", "rusher": "⚡", "ranged": "🏹",
                "floater": "◎", "tank": "🔰", "boss": "👑"}
        for e in self.data.enemies:
            ic = icon.get(e.get("ai_archetype", ""), "❓")
            self.listbox.insert(tk.END, f" {ic} {e['display_name']}")
        if self.current_id:
            idx = self.data.get_index(self.current_id)
            if idx >= 0:
                self.listbox.selection_clear(0, tk.END)
                self.listbox.selection_set(idx)

    def _on_list_select(self, _event):
        sel = self.listbox.curselection()
        if sel:
            idx = sel[0]
            if 0 <= idx < len(self.data.enemies):
                self._select(self.data.enemies[idx]["enemy_id"])

    def _select(self, enemy_id):
        idx = self.data.get_index(enemy_id)
        if idx < 0:
            return
        self.current_id = enemy_id
        e = self.data.enemies[idx]
        self._load_into_ui(e)
        self._update_summary(e)

    def _add_enemy(self):
        e = self.data.add()
        self._refresh_list()
        self._select(e["enemy_id"])

    def _duplicate_enemy(self):
        if not self.current_id:
            return
        idx = self.data.get_index(self.current_id)
        if idx < 0:
            return
        e = self.data.add(self.data.enemies[idx])
        self._refresh_list()
        self._select(e["enemy_id"])

    def _delete_enemy(self):
        if not self.current_id:
            return
        if messagebox.askyesno("确认删除", f"确定删除「{self.current_id}」？"):
            self.data.delete(self.current_id)
            self.current_id = None
            self._refresh_list()
            if self.data.enemies:
                self._select(self.data.enemies[0]["enemy_id"])
            else:
                self._clear_ui()

    # ── UI 加载 / 保存 ──

    def _load_into_ui(self, e):
        w = self._sections["basic"]["widgets"]
        w["display_name"].delete(0, tk.END); w["display_name"].insert(0, e.get("display_name", ""))
        w["enemy_id"].delete(0, tk.END); w["enemy_id"].insert(0, e.get("enemy_id", ""))
        self._set_float(w["max_hp"], e.get("max_hp", 50))
        self._set_float(w["attack"], e.get("attack", 10))
        self._set_float(w["defense"], e.get("defense", 5))

        w = self._sections["movement"]["widgets"]
        self._set_float(w["gravity"], e.get("gravity", 980))
        self._set_float(w["detection_radius"], e.get("detection_radius", 200))
        self._set_float(w["chase_speed"], e.get("chase_speed", 100))
        self._set_float(w["patrol_speed"], e.get("patrol_speed", 60))
        self._set_float(w["patrol_pause"], e.get("patrol_pause", 1.0))

        w = self._sections["attack"]["widgets"]
        w["attack_type"].set(self._label(e.get("attack_type", "melee"), ATTACK_TYPES))
        self._set_float(w["attack_radius"], e.get("attack_radius", 40))
        self._set_float(w["attack_cooldown"], e.get("attack_cooldown", 1.5))
        w["damage_formula_id"].set(self._label(e.get("damage_formula_id", "default"), FORMULA_OPTIONS))
        self._set_float(w["preferred_range_min"], e.get("preferred_range_min", 0))
        self._set_float(w["preferred_range_max"], e.get("preferred_range_max", 0))

        w = self._sections["skill"]["widgets"]
        w["special_ability"].set(self._label(e.get("special_ability", "none"), SKILL_OPTIONS))
        self._set_float(w["special_ability_cooldown"], e.get("special_ability_cooldown", 5.0))
        w["special_ability_trigger"].set(self._label(e.get("special_ability_trigger", "timer"), TRIGGER_OPTIONS))
        self._set_float(w["special_ability_hp_threshold"], e.get("special_ability_hp_threshold", 0.3))

        w = self._sections["visual"]["widgets"]
        cs = e.get("collision_size", {"x": 24, "y": 40})
        self._set_float(w["collision_size_x"], cs.get("x", 24))
        self._set_float(w["collision_size_y"], cs.get("y", 40))
        hs = e.get("hurtbox_size", {"x": 28, "y": 44})
        self._set_float(w["hurtbox_size_x"], hs.get("x", 28))
        self._set_float(w["hurtbox_size_y"], hs.get("y", 44))
        color = e.get("placeholder_color", {"r": 0.5, "g": 0.5, "b": 0.5})
        r, g, b = color["r"], color["g"], color["b"]
        w["placeholder_color"]._set(w["placeholder_color"], r, g, b)
        w["placeholder_color"]._label.config(text=f"({r:.2f}, {g:.2f}, {b:.2f})")
        w["placeholder_color"]._color = (r, g, b)
        self._set_float(w["drop_xp"], e.get("drop_xp", 10))

    def _collect_from_ui(self):
        idx = self.data.get_index(self.current_id)
        if idx < 0:
            return {}
        e = dict(self.data.enemies[idx])
        w = self._sections["basic"]["widgets"]
        e["display_name"] = w["display_name"].get()
        e["enemy_id"] = w["enemy_id"].get()
        e["max_hp"] = self._get_float(w["max_hp"], 50)
        e["attack"] = self._get_float(w["attack"], 10)
        e["defense"] = self._get_float(w["defense"], 5)
        w = self._sections["movement"]["widgets"]
        e["gravity"] = self._get_float(w["gravity"], 980)
        e["detection_radius"] = self._get_float(w["detection_radius"], 200)
        e["chase_speed"] = self._get_float(w["chase_speed"], 100)
        e["patrol_speed"] = self._get_float(w["patrol_speed"], 60)
        e["patrol_pause"] = self._get_float(w["patrol_pause"], 1.0)
        w = self._sections["attack"]["widgets"]
        e["attack_type"] = self._key(w["attack_type"].get(), ATTACK_TYPES)
        e["attack_radius"] = self._get_float(w["attack_radius"], 40)
        e["attack_cooldown"] = self._get_float(w["attack_cooldown"], 1.5)
        e["damage_formula_id"] = self._key(w["damage_formula_id"].get(), FORMULA_OPTIONS)
        e["preferred_range_min"] = self._get_float(w["preferred_range_min"], 0)
        e["preferred_range_max"] = self._get_float(w["preferred_range_max"], 0)
        e["ranged"] = e["attack_type"] in ("ranged", "mixed")
        w = self._sections["skill"]["widgets"]
        e["special_ability"] = self._key(w["special_ability"].get(), SKILL_OPTIONS)
        e["special_ability_cooldown"] = self._get_float(w["special_ability_cooldown"], 5.0)
        e["special_ability_trigger"] = self._key(w["special_ability_trigger"].get(), TRIGGER_OPTIONS)
        e["special_ability_hp_threshold"] = self._get_float(w["special_ability_hp_threshold"], 0.3)
        w = self._sections["visual"]["widgets"]
        e["collision_size"] = {"x": self._get_float(w["collision_size_x"], 24),
                                "y": self._get_float(w["collision_size_y"], 40)}
        e["hurtbox_size"] = {"x": self._get_float(w["hurtbox_size_x"], 28),
                              "y": self._get_float(w["hurtbox_size_y"], 44)}
        r, g, b = getattr(w["placeholder_color"], "_color", (0.5, 0.5, 0.5))
        e["placeholder_color"] = {"r": r, "g": g, "b": b}
        e["drop_xp"] = int(self._get_float(w["drop_xp"], 10))
        e["aerial"] = e.get("gravity", 980) == 0
        return e

    def _on_edit(self):
        if not self.current_id:
            return
        e = self._collect_from_ui()
        self.data.update(self.current_id, e)
        self._refresh_list()
        self._update_summary(e)

    # ── 摘要 ──

    def _update_summary(self, e):
        self.summary_text.config(state=tk.NORMAL)
        self.summary_text.delete("1.0", tk.END)

        self.summary_text.insert(tk.END, f"{e['display_name']} ({e['enemy_id']})\n", "title")
        self.summary_text.insert(tk.END, "─" * 30 + "\n")
        self.summary_text.insert(tk.END, f"HP: {e.get('max_hp', 50)}  ATK: {e.get('attack', 10)}  DEF: {e.get('defense', 5)}\n")

        an = {"patrol": "巡逻兵", "rusher": "突击兵", "ranged": "射手", "floater": "浮游", "tank": "重装", "boss": "Boss"}
        self.summary_text.insert(tk.END, f"类型: {an.get(e.get('ai_archetype', ''), '?')}\n")
        tn = {"melee": "近战", "ranged": "远程", "aoe": "AOE", "mixed": "混合"}
        self.summary_text.insert(tk.END, f"攻击: {tn.get(e.get('attack_type', ''), '?')}\n")
        self.summary_text.insert(tk.END, f"冷却: {e.get('attack_cooldown', 1.5)}s  范围: {e.get('attack_radius', 40)}px\n")
        self.summary_text.insert(tk.END, f"速度: {e.get('chase_speed', 100)}  索敌: {e.get('detection_radius', 200)}px\n")

        skill = e.get("special_ability", "none")
        if skill != "none":
            sn = {"spawn_ring": "弹幕", "summon": "召唤", "charge": "冲锋", "self_destruct": "自爆"}
            self.summary_text.insert(tk.END, f"技能: {sn.get(skill, skill)}\n")

        cs, hs = e.get("collision_size", {}), e.get("hurtbox_size", {})
        self.summary_text.insert(tk.END, f"碰撞: {cs.get('x', 24)}×{cs.get('y', 40)}\n")
        self.summary_text.insert(tk.END, f"受击: {hs.get('x', 28)}×{hs.get('y', 44)}\n")
        self.summary_text.insert(tk.END, "\n行为逻辑:\n", "sub")
        self._describe_behavior(e)

        self.summary_text.config(state=tk.DISABLED)
        self.summary_text.tag_config("title", font=("", 10, "bold"))
        self.summary_text.tag_config("sub", font=("", 9, "bold"))

    def _describe_behavior(self, e):
        arch = e.get("ai_archetype", "patrol")
        lines = []
        if arch == "patrol":
            lines.append("在路点间巡逻" + (f"（{len(e.get('patrol_points', []))} 个路点）" if e.get('patrol_points') else "（站桩）"))
            lines.append("检测到玩家 → 追击")
        elif arch == "rusher":
            lines.append("直接高速追击玩家")
        elif arch == "ranged":
            lines.append("保持距离远程射击")
            mn, mx = e.get("preferred_range_min", 0), e.get("preferred_range_max", 0)
            if mx > 0: lines.append(f"最优距离: {mn}~{mx}px")
        elif arch == "floater":
            lines.append("浮空追踪，无视地形")
        elif arch == "tank": lines.append("高血量站桩，缓慢追击")
        elif arch == "boss": lines.append("多阶段 Boss 战")
        lines.append(f"检测范围: {e.get('detection_radius', 200)}px")
        lines.append(f"攻击范围: {e.get('attack_radius', 40)}px")
        for line in lines:
            self.summary_text.insert(tk.END, f"  • {line}\n")

    # ── 工具 ──

    def _set_float(self, w, v):
        w.delete(0, tk.END); w.insert(0, f"{float(v):g}")

    def _get_float(self, w, d):
        try: return float(w.get())
        except: return d

    @staticmethod
    def _label(key, opts):
        for k, v in opts:
            if k == key: return v
        return opts[0][1] if opts else ""

    @staticmethod
    def _key(label, opts):
        for k, v in opts:
            if v == label: return k
        return opts[0][0] if opts else ""

    def _clear_ui(self):
        for sec in self._sections.values():
            for k, w in sec["widgets"].items():
                if isinstance(w, ttk.Entry): w.delete(0, tk.END)
                elif isinstance(w, ttk.Combobox): w.set("")
        self.summary_text.config(state=tk.NORMAL)
        self.summary_text.delete("1.0", tk.END)
        self.summary_text.config(state=tk.DISABLED)

    # ── 导出 / 导入 ──

    def _export_current(self):
        if not self.current_id: return messagebox.showinfo("提示", "请先选择一个敌人")
        self._do_export(self._collect_from_ui())

    def _export_all(self):
        if not messagebox.askyesno("确认", f"导出全部到:\n{EXPORT_DIR}"): return
        os.makedirs(EXPORT_DIR, exist_ok=True)
        c = sum(1 for e in self.data.enemies if self._do_export(e, False))
        messagebox.showinfo("完成", f"已导出 {c} 个敌人")

    def _do_export(self, e, show=True):
        try:
            content = export_enemy(e)
            os.makedirs(EXPORT_DIR, exist_ok=True)
            with open(os.path.join(EXPORT_DIR, f"{e['enemy_id']}.tres"), "w", encoding="utf-8") as f:
                f.write(content)
            if show: messagebox.showinfo("成功", f"已导出 → {EXPORT_DIR}")
            return True
        except Exception as ex:
            if show: messagebox.showerror("失败", str(ex))
            return False

    def _import_from_godot(self):
        d = filedialog.askdirectory(title="选择 data/enemies", initialdir=EXPORT_DIR)
        if not d: return
        imported = 0
        for fn in os.listdir(d):
            if not fn.endswith(".tres"): continue
            try:
                e = self._parse_tres(os.path.join(d, fn))
                if e and e.get("enemy_id"):
                    idx = self.data.get_index(e["enemy_id"])
                    if idx >= 0: self.data.enemies[idx] = e
                    else: self.data.enemies.append(e)
                    imported += 1
            except Exception:
                pass
        if imported:
            self.data.save(); self._refresh_list()
            if self.data.enemies: self._select(self.data.enemies[0]["enemy_id"])
            messagebox.showinfo("完成", f"导入了 {imported} 个敌人")
        else:
            messagebox.showinfo("完成", "未找到可导入的配置")

    def _parse_tres(self, path):
        e = _default()
        with open(path, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if "=" not in line: continue
                k, _, v = line.partition("=")
                k, v = k.strip(), v.strip()
                if k == "enemy_id": e["enemy_id"] = v.strip("\"")
                elif k == "display_name": e["display_name"] = v.strip("\"")
                elif k in ("max_hp", "attack", "defense", "gravity", "detection_radius",
                           "attack_radius", "attack_cooldown", "projectile_speed",
                           "patrol_speed", "chase_speed", "invulnerability_time",
                           "death_delay", "patrol_pause", "drop_xp"):
                    try: e[k] = float(v)
                    except: pass
                elif k == "ranged": e["ranged"] = v == "true"
                elif k == "placeholder_color":
                    p = v.strip("()").split(",")
                    if len(p) >= 3: e["placeholder_color"] = {"r": float(p[0]), "g": float(p[1]), "b": float(p[2])}
                elif k in ("collision_size", "hurtbox_size", "sprite_scale", "sprite_offset"):
                    p = v.strip("()").split(",")
                    if len(p) >= 2: e[k] = {"x": float(p[0].strip()), "y": float(p[1].strip())}
                elif k == "damage_formula_id": e["damage_formula_id"] = v.strip("\"")
        return e


def _rgb_hex(r, g, b):
    return f"#{int(r*255):02x}{int(g*255):02x}{int(b*255):02x}"


if __name__ == "__main__":
    EnemyEditor().run()

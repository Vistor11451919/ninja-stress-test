#!/usr/bin/env python3
"""
Ninja Art Timeline Editor v1.0
忍术时间线可视化编辑器 — 给策划用的拖拽搭建工具
"""

import json
import os
import tkinter as tk
from tkinter import ttk, messagebox, filedialog
from tres_exporter import export_ninja_art, export_timeline

_dark = False
def _toggle_dark():
    global _dark
    _dark = not _dark

LIGHT = {
    "bg": "#ffffff", "fg": "#000000", "panel": "#f0f0f0",
    "sub": "#e8e8e8", "entry": "#ffffff", "label": "#333333",
    "dim": "#888888", "select": "#cce5ff", "cursor": "#000000",
    "p_fg": "#000000",
    "step_bg": "#f0f0f0", "step_fg": "#000000", "step_delay": "#cc8800",
    "step_dim": "#666666",
}
DARK = {
    "bg": "#1a1a1a", "fg": "#e0e0e0", "panel": "#2a2a2a",
    "sub": "#222222", "entry": "#3a3a3a", "label": "#cccccc",
    "dim": "#888888", "select": "#4a6a9a", "cursor": "#ffffff",
    "p_fg": "#ffffff",
    "step_bg": "#2a2a2a", "step_fg": "#ffffff", "step_delay": "#ffcc00",
    "step_dim": "#aaaaaa",
}
_dark_mode = False
def C(key):
    return DARK[key] if _dark_mode else LIGHT[key]
def toggle_dark():
    global _dark_mode
    _dark_mode = not _dark_mode


DATA_DIR = os.path.dirname(os.path.abspath(__file__))
DATA_FILE = os.path.join(DATA_DIR, "ninja_arts.json")
GODOT_PROJECT = os.path.abspath(os.path.join(DATA_DIR, "..", ".."))

# 枚举映射（与 NinjaArt.gd 一致）
ELEMENT_NAMES = ["physical", "fire", "water", "wind", "lightning", "earth", "void"]
CATEGORY_NAMES = ["projectile", "melee", "heal", "buff", "debuff", "summon", "trap", "teleport", "field"]
EFFECT_IDS = [
    "spawn_projectile", "damage_area", "apply_buff", "apply_knockback",
    "spawn_effect", "heal", "status_effect", "teleport", "summon",
    "shield", "pull", "push", "aoe_field", "camera_shake", "spawn_ring"
]

# 每种效果的常用参数提示
EFFECT_PARAM_HINTS = {
    "spawn_projectile": ["scene(PackedScene)", "speed(float)", "damage(float)"],
    "damage_area": ["radius(float)", "damage(float)", "element(str)"],
    "heal": ["amount(float)"],
    "spawn_effect": ["scene(PackedScene)"],
    "apply_knockback": ["force(Vector2)"],
    "status_effect": ["status_id(str)", "duration(float)", "magnitude(float)"],
    "teleport": ["distance(float)"],
    "summon": ["scene(PackedScene)", "count(int)", "offset(Vector2)"],
    "shield": ["duration(float)", "damage_reduction(float)"],
    "pull": ["radius(float)", "force(float)"],
    "push": ["radius(float)", "force(float)"],
    "aoe_field": ["scene(PackedScene)", "duration(float)", "radius(float)"],
    "camera_shake": ["intensity(float)", "duration(float)"],
    "spawn_ring": ["count(int)", "radius(float)", "projectile_scene(PackedScene)", "speed(float)", "damage(float)"],
}


class StepCard(tk.Frame):
    """时间线上的单一步骤卡片"""

    def __init__(self, parent, step_data, index, on_select, on_move_left, on_move_right, on_delete):
        super().__init__(parent, bd=1, relief=tk.RAISED, padx=8, pady=4, bg=C("step_bg"))
        self.step_data = step_data
        self.index = index
        self.on_select = on_select
        self.configure(cursor="hand2")

        # delay 标签
        delay = step_data.get("delay", 0.0)
        tk.Label(self, text=f"{delay:.1f}s", font=("", 8), fg=C("step_delay"),
                 bg=C("step_bg")).pack()

        # effect_id 标签
        effect = step_data.get("effect_id", "?")
        tk.Label(self, text=effect, font=("", 9, "bold"),
                 fg=C("step_fg"), bg=C("step_bg")).pack()

        # 描述
        desc = step_data.get("description", "")
        if desc:
            tk.Label(self, text=desc, font=("", 7), fg=C("step_dim"),
                     bg=C("step_bg")).pack()

        # 操作按钮行
        btn_frame = tk.Frame(self, bg=C("step_bg"))
        btn_frame.pack(pady=(4, 0))
        if on_move_left is not None:
            ttk.Button(btn_frame, text="◀", width=2,
                       command=lambda: on_move_left(self.index, -1)).pack(side=tk.LEFT, padx=1)
            ttk.Button(btn_frame, text="▶", width=2,
                       command=lambda: on_move_right(self.index, 1)).pack(side=tk.LEFT, padx=1)
        ttk.Button(btn_frame, text="✕", width=2,
                   command=lambda: on_delete(self.index)).pack(side=tk.LEFT, padx=1)

        self.bind("<Button-1>", lambda e: on_select(self.index))
        for child in self.winfo_children():
            child.bind("<Button-1>", lambda e: on_select(self.index))


class NinjaArtEditor:
    """主编辑器窗口"""

    def __init__(self):
        self.root = tk.Tk()
        
        
        self._dark = False
        self._apply_theme()

        # 菜单栏
        bar = tk.Menu(self.root)
        vm = tk.Menu(bar, tearoff=0)
        vm.add_command(label="切换深色模式", command=self._toggle_theme)
        bar.add_cascade(label="视图", menu=vm)
        self.root.config(menu=bar)
        self.root.title("Ninja Art Timeline Editor v1.0")
        self.root.geometry("1200x700")
        

        # 数据
        self.data = {"schema_version": 1, "arts": []}
        self.current_art_idx = -1
        self.selected_step_idx = -1

        self._build_ui()
        self._load_data()

    
    def _toggle_theme(self):
        toggle_dark()
        self._apply_theme()

        # 菜单栏
        bar = tk.Menu(self.root)
        vm = tk.Menu(bar, tearoff=0)
        vm.add_command(label="切换深色模式", command=self._toggle_theme)
        bar.add_cascade(label="视图", menu=vm)
        self.root.config(menu=bar)

    def _apply_theme(self):
        c = C
        self.root.configure(bg=c("bg"))
        # Update StepCard colors aren't refreshed automatically.
        # The user will need to re-select the art after toggling.
        # For immediate effect, rebuild the UI panels
        for w in self.root.winfo_children():
            if isinstance(w, tk.Frame):
                try: w.configure(bg=c("bg"))
                except: pass

    def _build_ui(self):
            # 主布局：左（忍术列表） | 中（时间线+属性） | 右（步骤编辑）
            panes = ttk.PanedWindow(self.root, orient=tk.HORIZONTAL)
            panes.pack(fill=tk.BOTH, expand=True, padx=4, pady=4)
    
            # === 左侧：忍术列表 ===
            left_frame = tk.Frame(panes, bg=C("bg"))
            panes.add(left_frame, weight=1)
    
            tk.Label(left_frame, text="忍术列表", font=("", 12, "bold"),
                     fg=C("step_fg"), bg=C("bg")).pack(pady=(8, 4))
    
            list_frame = tk.Frame(left_frame, bg=C("bg"))
            list_frame.pack(fill=tk.BOTH, expand=True, padx=4)
    
            scrollbar = tk.Scrollbar(list_frame)
            scrollbar.pack(side=tk.RIGHT, fill=tk.Y)
    
            self.art_listbox = tk.Listbox(list_frame, bg=C("step_bg"), fg=C("step_fg"),
                                           selectbackground=C("select"),
                                           yscrollcommand=scrollbar.set,
                                           font=("", 10), height=20)
            self.art_listbox.pack(fill=tk.BOTH, expand=True)
            scrollbar.config(command=self.art_listbox.yview)
            self.art_listbox.bind("<<ListboxSelect>>", self._on_art_select)
    
            btn_frame1 = tk.Frame(left_frame, bg=C("bg"))
            btn_frame1.pack(fill=tk.X, pady=6, padx=4)
            ttk.Button(btn_frame1, text="+ 新建忍术", command=self._new_art).pack(side=tk.LEFT, padx=2)
            ttk.Button(btn_frame1, text="复制", command=self._duplicate_art).pack(side=tk.LEFT, padx=2)
            ttk.Button(btn_frame1, text="删除", command=self._delete_art).pack(side=tk.LEFT, padx=2)
    
            # === 中间：属性 + 时间线 ===
            center_frame = tk.Frame(panes, bg=C("bg"))
            panes.add(center_frame, weight=2)
    
            # --- 基础属性表单 ---
            prop_frame = tk.LabelFrame(center_frame, text="基础属性",
                                        fg=C("step_fg"), bg=C("sub"), padx=10, pady=6)
            prop_frame.pack(fill=tk.X, padx=4, pady=4)
    
            self._props = {}
            row = 0
            fields = [
                ("art_id", "ID"), ("art_name", "名称"),
                ("tier", "品级"), ("cooldown", "冷却(s)"),
                ("chakra_cost", "查克拉消耗"), ("cast_animation", "前摇动画"),
                ("cast_time", "前摇时间(s)"), ("hit_effect_scene", "命中特效"),
            ]
            for key, label in fields:
                tk.Label(prop_frame, text=label, fg=C("label"), bg=C("sub")).grid(row=row, column=0, sticky=tk.W, pady=2)
                entry = tk.Entry(prop_frame, bg=C("entry"), fg=C("step_fg"), insertbackground=C("cursor"))
                entry.grid(row=row, column=1, sticky=tk.EW, padx=6, pady=2)
                self._props[key] = entry
                row += 1
    
            # 元素下拉
            tk.Label(prop_frame, text="元素", fg=C("label"), bg=C("sub")).grid(row=row, column=0, sticky=tk.W, pady=2)
            self._element_var = tk.StringVar()
            element_menu = ttk.Combobox(prop_frame, textvariable=self._element_var,
                                         values=ELEMENT_NAMES, state="readonly")
            element_menu.grid(row=row, column=1, sticky=tk.EW, padx=6, pady=2)
            row += 1
    
            # 类型下拉
            tk.Label(prop_frame, text="类型", fg=C("label"), bg=C("sub")).grid(row=row, column=0, sticky=tk.W, pady=2)
            self._category_var = tk.StringVar()
            category_menu = ttk.Combobox(prop_frame, textvariable=self._category_var,
                                          values=CATEGORY_NAMES, state="readonly")
            category_menu.grid(row=row, column=1, sticky=tk.EW, padx=6, pady=2)
            row += 1
    
            prop_frame.grid_columnconfigure(1, weight=1)
    
            # --- 时间线画布 ---
            timeline_frame = tk.LabelFrame(center_frame, text="时间线",
                                            fg=C("step_fg"), bg=C("sub"), padx=10, pady=6)
            timeline_frame.pack(fill=tk.BOTH, expand=True, padx=4, pady=4)
    
            btn_frame2 = tk.Frame(timeline_frame, bg=C("sub"))
            btn_frame2.pack(fill=tk.X)
            ttk.Button(btn_frame2, text="+ 添加步骤", command=self._add_step).pack(side=tk.LEFT, padx=2)
    
            self._timeline_canvas = tk.Frame(timeline_frame, bg=C("step_bg"), height=120)
            self._timeline_canvas.pack(fill=tk.BOTH, expand=True, pady=6)
            self._timeline_canvas.pack_propagate(False)
    
            # === 右侧：步骤参数编辑 ===
            right_frame = tk.Frame(panes, bg=C("bg"))
            panes.add(right_frame, weight=1)
    
            self._step_editor = tk.LabelFrame(right_frame, text="步骤参数",
                                               fg=C("step_fg"), bg=C("sub"), padx=10, pady=6)
            self._step_editor.pack(fill=tk.BOTH, expand=True, padx=4, pady=4)
    
            # effect_id 下拉
            tk.Label(self._step_editor, text="effect_id", fg=C("label"), bg=C("sub")).pack(anchor=tk.W, pady=(6, 2))
            self._se_effect_var = tk.StringVar()
            self._se_effect_menu = ttk.Combobox(self._step_editor, textvariable=self._se_effect_var,
                                                  values=EFFECT_IDS, state="readonly")
            self._se_effect_menu.pack(fill=tk.X, pady=2)
            self._se_effect_menu.bind("<<ComboboxSelected>>", self._on_step_param_changed)
    
            # delay
            tk.Label(self._step_editor, text="delay (s)", fg=C("label"), bg=C("sub")).pack(anchor=tk.W, pady=(6, 2))
            self._se_delay = tk.Entry(self._step_editor, bg=C("entry"), fg=C("step_fg"), insertbackground=C("cursor"))
            self._se_delay.pack(fill=tk.X, pady=2)
            self._se_delay.bind("<KeyRelease>", self._on_step_param_changed)
    
            # vfx_scene
            tk.Label(self._step_editor, text="vfx_scene", fg=C("label"), bg=C("sub")).pack(anchor=tk.W, pady=(6, 2))
            self._se_vfx = tk.Entry(self._step_editor, bg=C("entry"), fg=C("step_fg"), insertbackground=C("cursor"))
            self._se_vfx.pack(fill=tk.X, pady=2)
            self._se_vfx.bind("<KeyRelease>", self._on_step_param_changed)
    
            # sound_id
            tk.Label(self._step_editor, text="sound_id", fg=C("label"), bg=C("sub")).pack(anchor=tk.W, pady=(6, 2))
            self._se_sound = tk.Entry(self._step_editor, bg=C("entry"), fg=C("step_fg"), insertbackground=C("cursor"))
            self._se_sound.pack(fill=tk.X, pady=2)
            self._se_sound.bind("<KeyRelease>", self._on_step_param_changed)
    
            # description
            tk.Label(self._step_editor, text="description", fg=C("label"), bg=C("sub")).pack(anchor=tk.W, pady=(6, 2))
            self._se_desc = tk.Entry(self._step_editor, bg=C("entry"), fg=C("step_fg"), insertbackground=C("cursor"))
            self._se_desc.pack(fill=tk.X, pady=2)
            self._se_desc.bind("<KeyRelease>", self._on_step_param_changed)
    
            # params 文本框
            tk.Label(self._step_editor, text="params (JSON 一行)", fg=C("label"), bg=C("sub")).pack(anchor=tk.W, pady=(6, 2))
            self._se_params = tk.Text(self._step_editor, bg=C("entry"), fg=C("step_fg"),
                                       height=8, insertbackground=C("cursor"))
            self._se_params.pack(fill=tk.BOTH, expand=True, pady=2)
            self._se_params.bind("<KeyRelease>", self._on_step_param_changed)
    
            # 参数提示标签
            self._se_hint = tk.Label(self._step_editor, text="",
                                      fg=C("dim"), bg=C("sub"), font=("", 7), justify=tk.LEFT)
            self._se_hint.pack(anchor=tk.W, pady=(2, 0))
    
            # === 底部工具栏 ===
            toolbar = tk.Frame(self.root, bg=C("bg"))
            toolbar.pack(fill=tk.X, padx=8, pady=6)
    
            ttk.Button(toolbar, text="💾 保存 JSON", command=self._save_data).pack(side=tk.LEFT, padx=4)
            ttk.Button(toolbar, text="📤 导出 .tres", command=self._export_single).pack(side=tk.LEFT, padx=4)
            ttk.Button(toolbar, text="📤 导出全部到 Godot", command=self._export_all).pack(side=tk.LEFT, padx=4)
            ttk.Button(toolbar, text="📂 导入 Godot .tres", command=self._import_tres).pack(side=tk.LEFT, padx=4)
    
            self._status_label = tk.Label(toolbar, text="就绪", fg=C("dim"), bg=C("bg"), anchor=tk.E)
            self._status_label.pack(side=tk.RIGHT, padx=8)
    
        # ==================== 数据操作 ====================
    
        def _load_data(self):
            if os.path.exists(DATA_FILE):
                try:
                    with open(DATA_FILE, "r", encoding="utf-8") as f:
                        self.data = json.load(f)
                except Exception as e:
                    messagebox.showerror("加载失败", f"无法读取 {DATA_FILE}\n{e}")
            self._refresh_art_list()
    
        def _save_data(self):
            self._save_current_props()
            try:
                with open(DATA_FILE, "w", encoding="utf-8") as f:
                    json.dump(self.data, f, ensure_ascii=False, indent=2)
                self._set_status(f"已保存到 {DATA_FILE}")
            except Exception as e:
                messagebox.showerror("保存失败", str(e))
    
        def _refresh_art_list(self):
            self.art_listbox.delete(0, tk.END)
            for art in self.data["arts"]:
                name = art.get("art_name", art.get("art_id", "?"))
                tier = art.get("tier", 1)
                self.art_listbox.insert(tk.END, f"[{tier}★] {name}")
    
        def _get_current_art(self):
            if 0 <= self.current_art_idx < len(self.data["arts"]):
                return self.data["arts"][self.current_art_idx]
            return None
    
        def _set_status(self, text):
            self._status_label.config(text=text)
            self.root.after(5000, lambda: self._status_label.config(text="就绪"))
    
        # ==================== 事件处理 ====================
    
        def _on_art_select(self, event):
            self._save_current_props()
            sel = self.art_listbox.curselection()
            if not sel:
                return
            self.current_art_idx = sel[0]
            self.selected_step_idx = -1
            self._load_current_props()
            self._refresh_timeline()
            self._clear_step_editor()
    
        def _new_art(self):
            new_id = f"art_{len(self.data['arts']) + 1}"
            new_art = {
                "art_id": new_id, "art_name": "新忍术", "element": 0, "category": 0,
                "tier": 1, "icon": "", "cooldown": 1.0, "chakra_cost": 10,
                "cast_animation": "ninja_art_cast", "cast_time": 0.0,
                "hit_effect_scene": "", "conditions": {},
                "timeline": {"timeline_id": new_id, "can_cancel": True, "steps": [
                    {"effect_id": "spawn_projectile", "delay": 0.0, "description": "新步骤",
                     "vfx_scene": "", "sound_id": "", "hitbox_override": {}, "params": {"damage": 10}}
                ]}
            }
            self.data["arts"].append(new_art)
            self._refresh_art_list()
            self.art_listbox.selection_clear(0, tk.END)
            self.art_listbox.selection_set(tk.END)
            self._on_art_select(None)
            self._set_status(f"已创建忍术: {new_id}")
    
        def _duplicate_art(self):
            art = self._get_current_art()
            if not art:
                return
            new_art = json.loads(json.dumps(art))
            new_art["art_id"] = art["art_id"] + "_copy"
            new_art["art_name"] = art["art_name"] + "(复制)"
            self.data["arts"].append(new_art)
            self._refresh_art_list()
            self._set_status(f"已复制: {art['art_id']}")
    
        def _delete_art(self):
            art = self._get_current_art()
            if not art:
                return
            if not messagebox.askyesno("确认删除", f"确定要删除「{art['art_name']}」？"):
                return
            self.data["arts"].pop(self.current_art_idx)
            self.current_art_idx = -1
            self._refresh_art_list()
            self._clear_props()
            self._clear_timeline()
            self._clear_step_editor()
            self._set_status(f"已删除: {art['art_name']}")
    
        # ==================== 属性表单 ====================
    
        def _load_current_props(self):
            art = self._get_current_art()
            if not art:
                return
            for key in ["art_id", "art_name", "cast_animation", "hit_effect_scene"]:
                self._props[key].delete(0, tk.END)
                self._props[key].insert(0, str(art.get(key, "")))
            for key in ["tier", "cooldown", "chakra_cost", "cast_time"]:
                self._props[key].delete(0, tk.END)
                self._props[key].insert(0, str(art.get(key, 0)))
            elem_idx = art.get("element", 0)
            if isinstance(elem_idx, int) and 0 <= elem_idx < len(ELEMENT_NAMES):
                self._element_var.set(ELEMENT_NAMES[elem_idx])
            cat_idx = art.get("category", 0)
            if isinstance(cat_idx, int) and 0 <= cat_idx < len(CATEGORY_NAMES):
                self._category_var.set(CATEGORY_NAMES[cat_idx])
    
        def _save_current_props(self):
            art = self._get_current_art()
            if not art:
                return
            for key in ["art_id", "art_name", "cast_animation", "hit_effect_scene"]:
                art[key] = self._props[key].get()
            for key in ["tier", "cooldown", "chakra_cost", "cast_time"]:
                try:
                    art[key] = float(self._props[key].get()) if "." in self._props[key].get() else int(self._props[key].get())
                except ValueError:
                    art[key] = 0
            try:
                art["element"] = ELEMENT_NAMES.index(self._element_var.get())
            except ValueError:
                art["element"] = 0
            try:
                art["category"] = CATEGORY_NAMES.index(self._category_var.get())
            except ValueError:
                art["category"] = 0
    
        def _clear_props(self):
            for entry in self._props.values():
                entry.delete(0, tk.END)
            self._element_var.set("")
            self._category_var.set("")
    
        # ==================== 时间线 ====================
    
        def _refresh_timeline(self):
            self._clear_timeline()
            art = self._get_current_art()
            if not art:
                return
            steps = art.get("timeline", {}).get("steps", [])
            if not steps:
                tk.Label(self._timeline_canvas, text="（空时间线，点击 + 添加步骤）",
                         fg=C("dim"), bg=C("step_bg")).pack(expand=True)
                return
    
            card_frame = tk.Frame(self._timeline_canvas, bg=C("step_bg"))
            card_frame.pack(expand=True, pady=10)
    
            for i, step in enumerate(steps):
                card = StepCard(
                    card_frame, step, i,
                    on_select=self._on_step_select,
                    on_move_left=self._move_step,
                    on_move_right=self._move_step,
                    on_delete=self._delete_step,
                )
                card.pack(side=tk.LEFT, padx=4)
    
        def _clear_timeline(self):
            for w in self._timeline_canvas.winfo_children():
                w.destroy()
    
        def _add_step(self):
            art = self._get_current_art()
            if not art:
                return
            timeline = art.setdefault("timeline", {"timeline_id": art["art_id"], "can_cancel": True, "steps": []})
            timeline["steps"].append({
                "effect_id": "spawn_projectile", "delay": 0.0,
                "description": "新步骤", "vfx_scene": "", "sound_id": "",
                "hitbox_override": {}, "params": {"damage": 10}
            })
            self._refresh_timeline()
            self._set_status("已添加步骤")
    
        def _delete_step(self, idx):
            art = self._get_current_art()
            if not art:
                return
            steps = art.get("timeline", {}).get("steps", [])
            if 0 <= idx < len(steps):
                steps.pop(idx)
                self.selected_step_idx = -1
                self._refresh_timeline()
                self._clear_step_editor()
                self._set_status("已删除步骤")
    
        def _move_step(self, idx, direction):
            """direction: -1 左移, 1 右移"""
            art = self._get_current_art()
            if not art:
                return
            steps = art.get("timeline", {}).get("steps", [])
            target = idx + direction
            if 0 <= target < len(steps):
                steps[idx], steps[target] = steps[target], steps[idx]
                self.selected_step_idx = target
                self._refresh_timeline()
                self._load_step_editor()
    
        def _on_step_select(self, idx):
            self._save_step_params()
            self.selected_step_idx = idx
            self._load_step_editor()
    
        # ==================== 步骤编辑器 ====================
    
        def _load_step_editor(self):
            art = self._get_current_art()
            if not art or self.selected_step_idx < 0:
                return
            steps = art.get("timeline", {}).get("steps", [])
            if self.selected_step_idx >= len(steps):
                return
            step = steps[self.selected_step_idx]
    
            self._se_effect_var.set(step.get("effect_id", ""))
            self._se_delay.delete(0, tk.END)
            self._se_delay.insert(0, str(step.get("delay", 0.0)))
            self._se_vfx.delete(0, tk.END)
            self._se_vfx.insert(0, step.get("vfx_scene", ""))
            self._se_sound.delete(0, tk.END)
            self._se_sound.insert(0, step.get("sound_id", ""))
            self._se_desc.delete(0, tk.END)
            self._se_desc.insert(0, step.get("description", ""))
            self._se_params.delete("1.0", tk.END)
            params = step.get("params", {})
            self._se_params.insert("1.0", json.dumps(params, ensure_ascii=False, indent=2))
    
            self._update_param_hint(step.get("effect_id", ""))
    
        def _clear_step_editor(self):
            self._se_effect_var.set("")
            self._se_delay.delete(0, tk.END)
            self._se_vfx.delete(0, tk.END)
            self._se_sound.delete(0, tk.END)
            self._se_desc.delete(0, tk.END)
            self._se_params.delete("1.0", tk.END)
            self._se_hint.config(text="")
    
        def _save_step_params(self):
            art = self._get_current_art()
            if not art or self.selected_step_idx < 0:
                return
            steps = art.get("timeline", {}).get("steps", [])
            if self.selected_step_idx >= len(steps):
                return
            step = steps[self.selected_step_idx]
            step["effect_id"] = self._se_effect_var.get()
            try:
                step["delay"] = float(self._se_delay.get())
            except ValueError:
                step["delay"] = 0.0
            step["vfx_scene"] = self._se_vfx.get()
            step["sound_id"] = self._se_sound.get()
            step["description"] = self._se_desc.get()
            try:
                text = self._se_params.get("1.0", tk.END).strip()
                step["params"] = json.loads(text) if text else {}
            except json.JSONDecodeError:
                pass
    
        def _on_step_param_changed(self, event=None):
            self._save_step_params()
            self._refresh_timeline()
            self._update_param_hint(self._se_effect_var.get())
    
        def _update_param_hint(self, effect_id):
            hints = EFFECT_PARAM_HINTS.get(effect_id, [])
            if hints:
                self._se_hint.config(text="参数提示:\n" + "\n".join(f"  • {h}" for h in hints))
            else:
                self._se_hint.config(text="")
    
        # ==================== 导出/导入 ====================
    
        def _export_single(self):
            art = self._get_current_art()
            if not art:
                messagebox.showinfo("提示", "请先选择一个忍术")
                return
            self._save_current_props()
            self._save_step_params()
    
            base_dir = os.path.join(GODOT_PROJECT, "data", "ninja_arts")
            timeline_dir = os.path.join(base_dir, "timelines")
            os.makedirs(timeline_dir, exist_ok=True)
    
            # 写 .tres
            art_path = os.path.join(base_dir, f"{art['art_id']}.tres")
            tl_path = os.path.join(timeline_dir, f"{art['art_id']}_timeline.tres")
    
            with open(art_path, "w", encoding="utf-8") as f:
                f.write(export_ninja_art(art))
            with open(tl_path, "w", encoding="utf-8") as f:
                f.write(export_timeline(art))
    
            self._set_status(f"已导出到 {art_path}")
    
        def _export_all(self):
            self._save_current_props()
            self._save_step_params()
    
            base_dir = os.path.join(GODOT_PROJECT, "data", "ninja_arts")
            timeline_dir = os.path.join(base_dir, "timelines")
            os.makedirs(timeline_dir, exist_ok=True)
    
            count = 0
            for art in self.data["arts"]:
                with open(os.path.join(base_dir, f"{art['art_id']}.tres"), "w", encoding="utf-8") as f:
                    f.write(export_ninja_art(art))
                with open(os.path.join(timeline_dir, f"{art['art_id']}_timeline.tres"), "w", encoding="utf-8") as f:
                    f.write(export_timeline(art))
                count += 1
    
            self._set_status(f"已导出 {count} 个忍术到 {base_dir}")
    
        def _import_tres(self):
            path = filedialog.askdirectory(title="选择 Godot 项目根目录")
            if not path:
                return
            arts_dir = os.path.join(path, "data", "ninja_arts")
            if not os.path.isdir(arts_dir):
                messagebox.showerror("错误", f"未找到 {arts_dir}\n请选择 Godot 项目根目录")
                return
    
            imported = 0
            for fname in os.listdir(arts_dir):
                if not fname.endswith(".tres") or fname.startswith("."):
                    continue
                fpath = os.path.join(arts_dir, fname)
                if "timeline" in fname:
                    continue
                try:
                    art = self._parse_tres(fpath)
                    if art:
                        # 检查是否已存在
                        existing = [a for a in self.data["arts"] if a["art_id"] == art["art_id"]]
                        if existing:
                            existing[0].update(art)
                        else:
                            self.data["arts"].append(art)
                        imported += 1
                except Exception as e:
                    print(f"导入 {fname} 失败: {e}")
    
            if imported:
                self._refresh_art_list()
                self._set_status(f"已导入 {imported} 个忍术")
            else:
                self._set_status("未找到可导入的忍术")
    
        def _parse_tres(self, path: str) -> dict:
            """增强版 .tres 解析器 — 支持 data_packet、多行 dict、timeline 导入"""
            art = {"timeline": {"steps": []}}
            with open(path, "r", encoding="utf-8") as f:
                content = f.read()
    
            # 多行解析：识别行首 key= 和跨行 dict { ... }
            lines = content.split("\n")
            i = 0
            while i < len(lines):
                line = lines[i].strip()
                i += 1
                if "=" not in line:
                    continue
    
                key, _, raw_val = line.partition("=")
                key = key.strip()
                val = raw_val.strip()
    
                # 跨行 dict 值：从 { 开始，匹配 } 结束
                if val.startswith("{"):
                    brace_depth = 1
                    dict_lines = [val]
                    while i < len(lines) and brace_depth > 0:
                        next_line = lines[i].strip()
                        i += 1
                        brace_depth += next_line.count("{") - next_line.count("}")
                        dict_lines.append(next_line)
                    val = " ".join(dict_lines)
                    # 保存 data_packet — 后续解析
                    if key == "data_packet":
                        parsed = self._parse_godot_dict(val)
                        if parsed:
                            art["data_packet"] = parsed
                            timeline_path = parsed.get("timeline", "")
                            if timeline_path:
                                art["timeline_path"] = timeline_path
                    elif key == "conditions":
                        parsed = self._parse_godot_dict(val)
                        if parsed:
                            art["conditions"] = parsed
                    continue
    
                # 普通行
                val = val.strip('"')
    
                if key == "art_id":
                    art["art_id"] = val
                elif key == "art_name":
                    art["art_name"] = val
                elif key == "element":
                    art["element"] = int(val) if val else 0
                elif key == "category":
                    art["category"] = int(val) if val else 0
                elif key == "tier":
                    art["tier"] = int(val) if val else 1
                elif key == "cooldown":
                    art["cooldown"] = float(val) if val else 1.0
                elif key == "chakra_cost":
                    art["chakra_cost"] = int(float(val)) if val else 10
                elif key == "cast_animation":
                    art["cast_animation"] = val or "ninja_art_cast"
                elif key == "cast_time":
                    art["cast_time"] = float(val) if val else 0.0
                elif key == "hit_effect_scene":
                    art["hit_effect_scene"] = val or ""
    
            art.setdefault("element", 0)
            art.setdefault("category", 0)
            art.setdefault("tier", 1)
            art.setdefault("cooldown", 1.0)
            art.setdefault("chakra_cost", 10)
            art.setdefault("cast_animation", "ninja_art_cast")
            art.setdefault("cast_time", 0.0)
            art.setdefault("hit_effect_scene", "")
            art.setdefault("conditions", {})
            if "data_packet" not in art:
                art["data_packet"] = {}
    
            # 尝试导入 timeline 步骤
            if art.get("timeline_path"):
                self._import_timeline_steps(art)
    
            return art
    
        def _parse_godot_dict(self, text: str) -> dict:
            """解析 Godot 字典字面量 `{"key": value, ...}` 为 Python dict"""
            result = {}
            # 去除首尾 { } 和空白
            text = text.strip()
            if text.startswith("{"):
                text = text[1:]
            if text.endswith("}"):
                text = text[:-1]
            text = text.strip()
            if not text:
                return result
    
            # 简单解析 key: value 对，支持带引号的 key
            tokens = text.split(",")
            for token in tokens:
                token = token.strip()
                if ":" not in token:
                    continue
                k, _, v = token.partition(":")
                k = k.strip().strip('"')
                v = v.strip().strip('"')
                result[k] = v
            return result
    
        def _import_timeline_steps(self, art: dict):
            """从 timeline .tres 文件导入步骤"""
            tl_path = art.get("timeline_path", "")
            if not tl_path:
                return
            # 从 res:// 路径转到文件系统路径
            # tl_path 格式: res://data/ninja_arts/timelines/xxx_timeline.tres
            if tl_path.startswith("res://"):
                rel_path = tl_path[6:]  # 去掉 res://
                # 从 arts_dir 反推 timeline 路径
                arts_dir = os.path.join(GODOT_PROJECT, "data", "ninja_arts")
                fs_path = os.path.join(arts_dir, rel_path)
                if os.path.isfile(fs_path):
                    self._parse_timeline_tres(fs_path, art)
    
        def _parse_timeline_tres(self, path: str, art: dict):
            """解析 timeline .tres 提取 steps"""
            steps = []
            with open(path, "r", encoding="utf-8") as f:
                content = f.read()
    
            # 在 steps = [...] 数组中提取每个 dict
            lines = content.split("\n")
            full_text = " ".join(line.strip() for line in lines)
    
            # 定位 steps = [ ... ]
            steps_match = full_text.find("steps = [")
            if steps_match < 0:
                return
            steps_start = steps_match + len("steps = [")
            # 找到配对的 ]
            brace_depth = 1
            i = steps_start
            while i < len(full_text) and brace_depth > 0:
                if full_text[i] == "[":
                    brace_depth += 1
                elif full_text[i] == "]":
                    brace_depth -= 1
                i += 1
            steps_text = full_text[steps_start:i-1]
    
            if not steps_text.strip():
                return
    
            # 按 }, { 分割步骤
            import re
            # 将每个 { ... } 提取为一个 step 文本块
            step_blocks = re.findall(r'\{([^{}]*)\}', steps_text)
            for block in step_blocks:
                step = self._parse_step_params(block.strip())
                if step:
                    steps.append(step)
    
            if steps:
                art["timeline"] = {
                    "timeline_id": art.get("art_id", ""),
                    "can_cancel": True,
                    "steps": steps,
                }
    
        def _parse_step_params(self, text: str) -> dict:
            """从 Godot dict 文本解析单个 step 参数"""
            step = {}
            if not text:
                return step
            # 按逗号分割键值对（忽略逗号在引号内的）
            parts = []
            current = ""
            in_quotes = False
            for ch in text:
                if ch == '"':
                    in_quotes = not in_quotes
                    current += ch
                elif ch == ',' and not in_quotes:
                    parts.append(current)
                    current = ""
                else:
                    current += ch
            if current:
                parts.append(current)
    
            for part in parts:
                part = part.strip()
                if ":" not in part:
                    continue
                k, _, v = part.partition(":")
                k = k.strip().strip('"')
                v = v.strip()
    
                # 处理字典值 (嵌套 params)
                if v.startswith("{") and ("scene" in v.lower() or "damage" in v.lower() or "speed" in v.lower()):
                    nested = self._parse_godot_dict(v)
                    step["params"] = nested
                    continue
                # 处理嵌套 dict 更通用的方式
                if v.startswith("{"):
                    nested = self._parse_godot_dict(v)
                    step["params"] = nested
                    continue
    
                v = v.strip('"')
                if k == "effect_id":
                    step["effect_id"] = v
                elif k == "delay":
                    step["delay"] = float(v) if v else 0.0
                elif k == "description":
                    step["description"] = v
                elif k == "vfx_scene":
                    step["vfx_scene"] = v
                elif k == "sound_id":
                    step["sound_id"] = v
    
            # 如果 params 没被解析出来，设默认
            if "params" not in step:
                step["params"] = {}
            # 确保有效
            step.setdefault("effect_id", "spawn_projectile")
            step.setdefault("delay", 0.0)
            step.setdefault("description", "")
            step.setdefault("vfx_scene", "")
            step.setdefault("sound_id", "")
    
            return step
    
        def run(self):
            self.root.mainloop()
    
    
if __name__ == "__main__":
    app = NinjaArtEditor()
    app.run()

extends Node2D
## M6 标题画面：开始 / 操作说明 / 退出

const GAME_SCENE := "res://scenes/rogue/rogue_test_level.tscn"

var _started := false


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TitleUI"
	add_child(layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.05, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	center.add_child(box)

	var title := Label.new()
	title.text = "忍者·地牢试炼"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	title.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.0, 1))
	title.add_theme_constant_override("outline_size", 6)
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "程序化生成 · 忍者动作肉鸽"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.add_theme_color_override("font_color", Color(0.75, 0.7, 0.85))
	box.add_child(subtitle)

	var controls := Label.new()
	controls.text = "WASD 移动 / 空格 跳跃\nJ 攻击 · K/L 忍术 · Shift 冲刺\nE 互动（商店/休息/事件/神龛）· I 背包\nM 地图 · R 重开 · N 下一层（调试）"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 18)
	controls.add_theme_color_override("font_color", Color(0.9, 0.9, 0.92))
	box.add_child(controls)

	var start_hint := Label.new()
	start_hint.text = "按 回车 / 空格 开始 · Q 退出"
	start_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	start_hint.add_theme_font_size_override("font_size", 24)
	start_hint.add_theme_color_override("font_color", Color(0.5, 1.0, 0.6))
	start_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	start_hint.add_theme_constant_override("outline_size", 3)
	box.add_child(start_hint)

	var blink := create_tween().set_loops()
	blink.tween_property(start_hint, "modulate:a", 0.35, 0.7)
	blink.tween_property(start_hint, "modulate:a", 1.0, 0.7)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ENTER, KEY_SPACE:
			_start_game()
		KEY_Q, KEY_ESCAPE:
			get_tree().quit()


func _start_game() -> void:
	if _started:
		return
	_started = true
	get_tree().change_scene_to_file(GAME_SCENE)

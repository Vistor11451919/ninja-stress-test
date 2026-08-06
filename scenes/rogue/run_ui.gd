class_name RunUI
extends CanvasLayer
## M4：局末结算界面 — 死亡 / 胜利 + 重开提示

var panel: Control = null
var title_label: Label = null
var detail_label: Label = null


func _ready() -> void:
	layer = 20
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.78)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)

	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 52)
	title_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	title_label.add_theme_constant_override("outline_size", 5)
	box.add_child(title_label)

	detail_label = Label.new()
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail_label.add_theme_font_size_override("font_size", 24)
	detail_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	detail_label.add_theme_constant_override("outline_size", 3)
	box.add_child(detail_label)

	var hint := Label.new()
	hint.text = "按 R 重新开始（新种子）"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	box.add_child(hint)
	hide_panel()


func show_game_over(floor: int) -> void:
	title_label.text = "你死了"
	title_label.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
	detail_label.text = "本次到达：第 %d 层\n击杀 %d · 获得货币 %d · 强化 %d 次" % [
		floor,
		RogueRun.kills,
		RogueRun.total_currency_gained,
		RogueRun.attack_buffs,
	]
	show_panel()


func show_victory(floor: int) -> void:
	title_label.text = "胜利！"
	title_label.add_theme_color_override("font_color", Color(0.4, 1, 0.5))
	detail_label.text = "通关楼层：第 %d 层\n击杀 %d · 获得货币 %d · 强化 %d 次" % [
		floor,
		RogueRun.kills,
		RogueRun.total_currency_gained,
		RogueRun.attack_buffs,
	]
	show_panel()


func show_panel() -> void:
	panel.visible = true


func hide_panel() -> void:
	panel.visible = false


func is_showing() -> bool:
	return panel != null and panel.visible

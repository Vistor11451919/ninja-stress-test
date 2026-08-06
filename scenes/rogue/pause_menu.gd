class_name PauseMenu
extends CanvasLayer
## M6 暂停菜单：继续 / 重新开始 / 返回标题 / 退出

signal resume_requested
signal restart_requested
signal title_requested
signal quit_requested

var panel: Control = null


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)

	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.72)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title := Label.new()
	title.text = "暂停"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	title.add_theme_constant_override("outline_size", 4)
	box.add_child(title)

	var buttons := [
		["继续", _on_resume_pressed],
		["重新开始", _on_restart_pressed],
		["返回标题", _on_title_pressed],
		["退出游戏", _on_quit_pressed],
	]
	for item in buttons:
		var button := Button.new()
		button.text = item[0]
		button.custom_minimum_size = Vector2(240, 46)
		button.add_theme_font_size_override("font_size", 24)
		button.pressed.connect(item[1])
		box.add_child(button)

	var hint := Label.new()
	hint.text = "ESC 继续"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	box.add_child(hint)

	panel.visible = false


func open() -> void:
	if panel == null:
		return
	get_tree().paused = true
	panel.visible = true
	var first := _find_first_button()
	if first != null:
		first.grab_focus()


func close() -> void:
	if panel == null:
		return
	get_tree().paused = false
	panel.visible = false


func is_open() -> bool:
	return panel != null and panel.visible


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if is_open():
			close()
			resume_requested.emit()


func _find_first_button() -> Button:
	var center := panel.get_child(1) as CenterContainer
	if center == null:
		return null
	var box := center.get_child(0) as VBoxContainer
	if box == null:
		return null
	for child in box.get_children():
		if child is Button:
			return child
	return null


func _on_resume_pressed() -> void:
	close()
	resume_requested.emit()


func _on_restart_pressed() -> void:
	close()
	restart_requested.emit()


func _on_title_pressed() -> void:
	close()
	title_requested.emit()


func _on_quit_pressed() -> void:
	close()
	quit_requested.emit()

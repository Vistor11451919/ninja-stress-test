extends CanvasLayer

## 忍术选择器 HUD
## 显示已装备忍术，支持数字键 1-0 切换

const ART_DIR = "res://data/ninja_arts/"

var _art_buttons: Array = []
var _art_resources: Array = []
var _selected_index: int = 0

func _ready():
	# 读取所有装备的忍术
	var arts = []
	for i in range(10):
		var art = DataManager.get_equipped_ninja_art(i)
		if art:
			arts.append(art)
	if arts.is_empty():
		# 回退：手动加载
		var ids = [
			"shuriken", "heal", "flare", "ice_shard", "wind_slash",
			"razor_ring", "teleport", "explosion", "healing_aura",
			"summon_decoy"
		]
		for a in ids:
			var r = load(ART_DIR + a + ".tres")
			if r:
				arts.append(r)

	_art_resources = arts
	_build_ui()

	# 初始发送选择
	_update_player_art()


func _build_ui():
	var panel = ColorRect.new()
	panel.name = "ArtPanel"
	panel.color = Color(0, 0, 0, 0.5)
	panel.size = Vector2(800, 48)
	panel.position = Vector2(0, 0)
	add_child(panel)

	var hbox = HBoxContainer.new()
	hbox.name = "ArtHBox"
	hbox.position = Vector2(8, 8)
	panel.add_child(hbox)

	for i in range(_art_resources.size()):
		var art = _art_resources[i]
		var btn = Button.new()
		btn.text = "%d: %s" % [(i + 1) % 10, art.get("art_name", "?")]
		btn.custom_minimum_size = Vector2(70, 32)
		btn.size = Vector2(70, 32)
		if i == _selected_index:
			btn.modulate = Color(1, 0.8, 0.2)
		btn.connect("pressed", Callable(self, "_on_art_selected").bind(i))
		hbox.add_child(btn)
		_art_buttons.append(btn)

	# 查克拉显示
	var chakra_label = Label.new()
	chakra_label.name = "ChakraLabel"
	chakra_label.text = "Chakra: " + str(DataManager.get_attr("chakra", 0))
	chakra_label.position = Vector2(10, 50)
	add_child(chakra_label)


func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		# 数字键 1-9, 0 → 索引 0-9
		var key_idx = -1
		if event.keycode >= KEY_1 and event.keycode <= KEY_9:
			key_idx = event.keycode - KEY_1
		elif event.keycode == KEY_0:
			key_idx = 9

		if key_idx >= 0 and key_idx < _art_resources.size():
			_select_art(key_idx)


func _on_art_selected(index: int):
	_select_art(index)


func _select_art(index: int):
	if index < 0 or index >= _art_resources.size():
		return
	_selected_index = index
	_update_ui()
	_update_player_art()


func _update_ui():
	for i in range(_art_buttons.size()):
		var btn = _art_buttons[i]
		btn.modulate = Color(1, 0.8, 0.2) if i == _selected_index else Color.WHITE


func _update_player_art():
	# 更新 UI 提示
	var art = _art_resources[_selected_index] if _art_resources.size() > 0 else null
	var name_label = get_node_or_null("ArtPanel/ArtHBox")
	if name_label and art:
		var art_name = art.get("art_name", "?")
		var cost = art.get("chakra_cost", 0)
		print("  选中忍术: %s (查克拉: %d)" % [art_name, cost])

	# 更新查克拉显示
	var cl = get_node_or_null("ChakraLabel")
	if cl:
		cl.text = "Chakra: " + str(DataManager.get_attr("chakra", 0))

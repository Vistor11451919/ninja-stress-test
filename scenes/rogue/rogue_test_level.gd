extends Node2D
## 肉鸽测试关卡（M4）：一局闭环 — Boss 传送门 / 死亡 / 结算 / 重开

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

@export var seed_value: int = -1
@export var start_floor: int = 1

var run: RunManager = null
var floor_root: Node2D = null
var player: Node2D = null
var info_label: Label = null
var map_viewer: DebugMapViewer = null
var run_ui: RunUI = null
var pause_menu: PauseMenu = null
var hp_bar: ProgressBar = null
var chakra_bar: ProgressBar = null
var _last_graph: LevelGraph = null
var _boss_room: LevelGraph.RoomNode = null
var _boss_portal: FloorPortal = null
var _ended: bool = false


func _ready() -> void:
	run = RogueRun
	run.start_run(seed_value)
	if not EventBus.enemy_died.is_connected(_on_enemy_died):
		EventBus.enemy_died.connect(_on_enemy_died)
	if not EventBus.boss_defeated.is_connected(_on_boss_defeated):
		EventBus.boss_defeated.connect(_on_boss_defeated)
	if not RogueRun.currency_changed.is_connected(_on_currency_changed):
		RogueRun.currency_changed.connect(_on_currency_changed)
	_build_hud()
	add_child(preload("res://scenes/ui/inventory_ui.tscn").instantiate())
	run_ui = RunUI.new()
	run_ui.name = "RunUI"
	add_child(run_ui)
	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	pause_menu.resume_requested.connect(func() -> void: pass)
	pause_menu.restart_requested.connect(_on_restart_requested)
	pause_menu.title_requested.connect(_on_title_requested)
	pause_menu.quit_requested.connect(func() -> void: get_tree().quit())
	add_child(pause_menu)
	_build_floor(start_floor)


func _process(_delta: float) -> void:
	_check_player_death()


func _build_floor(floor: int) -> void:
	if floor <= 1:
		# 新一局/回第 1 层时恢复满状态（修复死亡后重开秒死）
		DataManager.set_attr("hp", DataManager.get_attr("max_hp", 100.0))
		DataManager.set_attr("chakra", DataManager.get_attr("max_chakra", 50.0))
		_show_tutorial_hint()
	_ended = false
	_boss_room = null
	_boss_portal = null
	if run_ui != null:
		run_ui.hide_panel()
	if floor_root != null:
		floor_root.queue_free()
	floor_root = Node2D.new()
	floor_root.name = "FloorRoot"
	add_child(floor_root)

	var generator := FloorGenerator.new()
	var graph := generator.generate_floor(run.floor_seed(), floor)
	RoomPlacer.new().place(graph, floor_root)
	ContentPlacer.new().fill(graph, floor)

	for room in graph.get_rooms():
		var base := room.instanced_node
		if base != null and base.has_signal("exit_door_entered"):
			base.exit_door_entered.connect(_on_exit_door.bind(room))

	player = PLAYER_SCENE.instantiate()
	if player.has_node("Visuals/Sprite2D"):
		var player_sprite := player.get_node("Visuals/Sprite2D") as Sprite2D
		player_sprite.texture = PixelArt.ninja_texture()
	floor_root.add_child(player)
	var start_room := graph.get_start()
	player.global_position = start_room.position + start_room.template.start_point

	if map_viewer == null:
		map_viewer = DebugMapViewer.new()
		map_viewer.name = "DebugMap"
		add_child(map_viewer)
	map_viewer.refresh(graph)
	_last_graph = graph
	_update_hud(graph)


func _check_player_death() -> void:
	if _ended or run == null or run.is_finished:
		return
	if DataManager.get_attr("hp", 1.0) <= 0.0:
		_end_run(false)


func _on_boss_defeated(_boss_id: int) -> void:
	if _ended or _last_graph == null:
		return
	call_deferred("_spawn_boss_portal")


func _spawn_boss_portal() -> void:
	if _ended or _last_graph == null or _boss_portal != null:
		return
	if _boss_room == null:
		for room in _last_graph.get_rooms():
			if room.template.room_type == RoomTemplate.RoomType.BOSS and room.instanced_node != null:
				_boss_room = room
				break
	if _boss_room == null or _boss_portal != null:
		return
	_boss_portal = FloorPortal.new()
	_boss_portal.name = "FloorPortal"
	_boss_room.instanced_node.add_child(_boss_portal)
	var floor_top := _boss_room.template.room_rect.end.y - RoomBase.FLOOR_HEIGHT
	_boss_portal.position = Vector2(_boss_room.template.room_rect.size.x * 0.5, floor_top - 26.0)
	_boss_portal.portal_entered.connect(_on_portal_entered)
	_update_hud(_last_graph)


func _on_portal_entered(_body: Node2D) -> void:
	if _ended:
		return
	if run.is_last_floor():
		_end_run(true)
	else:
		run.next_floor()
		call_deferred("_build_floor", run.current_floor)


func _end_run(won: bool) -> void:
	if _ended:
		return
	_ended = true
	run.finish_run(won)
	if won:
		run_ui.show_victory(run.current_floor)
		print("[肉鸽] 胜利！通关第 %d 层" % run.current_floor)
	else:
		run_ui.show_game_over(run.current_floor)
		print("[肉鸽] 死亡 — 到达第 %d 层" % run.current_floor)


func _on_enemy_died(_entity_id: int, position: Vector2) -> void:
	if floor_root == null or run == null or run.is_finished:
		return
	if run != null:
		run.add_kill()
	var pickup := ItemPickup.new()
	pickup.pickup_type = "currency"
	pickup.amount = 7 + run.current_floor * 3
	pickup.global_position = position
	floor_root.add_child(pickup)


func _on_currency_changed(_amount: int) -> void:
	if _last_graph != null:
		_update_hud(_last_graph)


func _on_exit_door(body: Node2D, room: LevelGraph.RoomNode) -> void:
	if body != player:
		return
	print("[肉鸽] 穿过 %s 的出口" % room.template.template_name)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	hp_bar = _make_bar(layer, Color(0.85, 0.2, 0.2), Vector2(8, 34))
	chakra_bar = _make_bar(layer, Color(0.2, 0.45, 0.95), Vector2(8, 52))
	info_label = Label.new()
	info_label.name = "RunInfo"
	info_label.position = Vector2(8, 74)
	info_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	info_label.add_theme_constant_override("outline_size", 3)
	info_label.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(info_label)


func _make_bar(parent: Node, color: Color, pos: Vector2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = pos
	bar.size = Vector2(180, 14)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", _bar_style(Color(0.08, 0.08, 0.1)))
	bar.add_theme_stylebox_override("fill", _bar_style(color))
	parent.add_child(bar)
	return bar


func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(3)
	return style


func _update_hud(graph: LevelGraph) -> void:
	if info_label == null:
		return
	hp_bar.max_value = DataManager.get_attr("max_hp", 100.0)
	hp_bar.value = DataManager.get_attr("hp", 0.0)
	chakra_bar.max_value = DataManager.get_attr("max_chakra", 50.0)
	chakra_bar.value = DataManager.get_attr("chakra", 0.0)
	var main_count := 0
	var branch_count := 0
	for room in graph.get_rooms():
		match room.template.room_type:
			RoomTemplate.RoomType.START, RoomTemplate.RoomType.COMBAT, RoomTemplate.RoomType.ELITE, RoomTemplate.RoomType.BOSS:
				main_count += 1
			_:
				branch_count += 1
	var extra := " 传送门已开启" if _boss_portal != null else ""
	var buff_text := " 强化x%d" % run.attack_buffs if run.attack_buffs > 0 else ""
	info_label.text = "种子:%d 楼层:%d/%d 主线:%d 支线:%d 货币:%d%s%s | R=重建/重开 N=下一层 M=地图 E=互动" % [
		run.current_seed,
		run.current_floor,
		run.max_floors,
		main_count,
		branch_count,
		run.currency,
		extra,
		buff_text,
	]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				if not _ended and run_ui != null and not run_ui.is_showing() and pause_menu != null:
					if pause_menu.is_open():
						pause_menu.close()
					else:
						pause_menu.open()
			KEY_R:
				if run != null and run.is_finished:
					run.start_run(-1)
				_build_floor(run.current_floor)
			KEY_N:
				if run != null and not run.is_finished:
					run.next_floor()
					_build_floor(run.current_floor)
			KEY_M:
				if map_viewer != null:
					map_viewer.visible = not map_viewer.visible


func _on_restart_requested() -> void:
	if run == null:
		return
	run.start_run(-1)
	_build_floor(run.current_floor)


func _on_title_requested() -> void:
	get_tree().change_scene_to_file("res://scenes/rogue/title_screen.tscn")


func _show_tutorial_hint() -> void:
	if info_label == null:
		return
	var hint := Label.new()
	hint.name = "TutorialHint"
	hint.text = "目标：穿过 3 层地牢，击败守关 Boss\n宝箱 / 商店 / 休息点按 E 互动 · 强化神龛触碰后攻击 +10%"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(-400, -110)
	hint.size = Vector2(800, 64)
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color(1, 1, 0.85))
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	hint.add_theme_constant_override("outline_size", 3)
	info_label.get_parent().add_child(hint)
	var tween := hint.create_tween()
	tween.tween_interval(6.0)
	tween.tween_property(hint, "modulate:a", 0.0, 1.2)
	tween.tween_callback(hint.queue_free)

extends GutTest
## M6 UX/内容测试：运行统计 / 强化神龛 / 标题与暂停 / 宝箱强化房 / 结算文案


func test_run_stats_reset_on_new_run() -> void:
	RogueRun.start_run(123)
	RogueRun.add_kill()
	RogueRun.add_currency(8)
	RogueRun.add_attack_buff()
	DataManager.set_attr("attack", 13.2)
	assert_eq(RogueRun.kills, 1)
	assert_eq(RogueRun.currency, 8)
	assert_eq(RogueRun.total_currency_gained, 8)
	assert_eq(RogueRun.attack_buffs, 1)
	RogueRun.start_run(-1)
	assert_eq(RogueRun.kills, 0, "新一局击杀应清零")
	assert_eq(RogueRun.currency, 0, "新一局货币应清零")
	assert_eq(RogueRun.total_currency_gained, 0, "新一局累计货币应清零")
	assert_eq(RogueRun.attack_buffs, 0, "新一局强化应清零")
	assert_almost_eq(DataManager.get_attr("attack", 0.0), 10.0, 0.001, "新一局攻击应回到基础值")


func test_buff_shrine_activates_once() -> void:
	RogueRun.start_run(7)
	DataManager.set_attr("attack", 10.0)
	var shrine := BuffShrine.new()
	add_child_autofree(shrine)
	var body := CharacterBody2D.new()
	add_child_autofree(body)
	shrine._on_body_entered(body)
	assert_almost_eq(DataManager.get_attr("attack", 0.0), 11.0, 0.001, "触碰后攻击应 +10%")
	assert_eq(RogueRun.attack_buffs, 1)
	shrine._on_body_entered(body)
	assert_eq(RogueRun.attack_buffs, 1, "神龛只能生效一次")
	assert_almost_eq(DataManager.get_attr("attack", 0.0), 11.0, 0.001, "重复触碰不应再次强化")


func test_title_screen_builds() -> void:
	var title: Node = load("res://scenes/rogue/title_screen.tscn").instantiate()
	add_child_autofree(title)
	await get_tree().process_frame
	assert_not_null(title.get_node_or_null("TitleUI"), "标题 UI 应已构建")


func test_pause_menu_builds_closed() -> void:
	var pause := PauseMenu.new()
	add_child_autofree(pause)
	await get_tree().process_frame
	assert_false(pause.is_open(), "暂停菜单默认应隐藏")
	assert_not_null(pause.panel)


func test_treasure_buff_variety_by_floor() -> void:
	var graph := LevelGraph.new()
	var template := TemplateLibrary.make_default(RoomTemplate.RoomType.TREASURE)
	for x in range(10):
		var room := graph.add_room(template.duplicate(), Vector2i(x, 0))
		room.position = Vector2(x * 1280.0, 0.0)
		var root := Node2D.new()
		add_child_autofree(root)
		room.instanced_node = root
	ContentPlacer.new().fill(graph, 3)
	var buff_count := 0
	for room in graph.get_rooms():
		for child in room.instanced_node.get_children():
			if child is BuffShrine:
				buff_count += 1
	assert_between(buff_count, 1, 9, "2F+ 宝箱房应有一定概率出现强化神龛")

	var graph_floor1 := LevelGraph.new()
	var root1 := Node2D.new()
	add_child_autofree(root1)
	var room1 := graph_floor1.add_room(template.duplicate(), Vector2i.ZERO)
	room1.instanced_node = root1
	ContentPlacer.new().fill(graph_floor1, 1)
	var floor1_buffs := 0
	for child in root1.get_children():
		if child is BuffShrine:
			floor1_buffs += 1
	assert_eq(floor1_buffs, 0, "第 1 层宝箱房不应出强化神龛")


func test_run_ui_shows_stats() -> void:
	RogueRun.start_run(99)
	RogueRun.add_kill()
	RogueRun.add_currency(20)
	RogueRun.add_attack_buff()
	var ui := RunUI.new()
	add_child_autofree(ui)
	await get_tree().process_frame
	ui.show_victory(3)
	assert_true(ui.detail_label.text.contains("击杀 1"), "结算应显示击杀数")
	assert_true(ui.detail_label.text.contains("获得货币 20"), "结算应显示货币")
	assert_true(ui.detail_label.text.contains("强化 1 次"), "结算应显示强化次数")
	ui.hide_panel()


func test_rogue_level_smoke_loads() -> void:
	RogueRun.start_run(2026)
	var level: Node = load("res://scenes/rogue/rogue_test_level.tscn").instantiate()
	add_child_autofree(level)
	await get_tree().process_frame
	await get_tree().physics_frame
	assert_not_null(level.get_node_or_null("FloorRoot"), "主关卡应生成 FloorRoot")
	assert_not_null(level.get_node_or_null("HUD"), "主关卡应生成 HUD")
	assert_not_null(level.get_node_or_null("PauseMenu"), "主关卡应挂载暂停菜单")

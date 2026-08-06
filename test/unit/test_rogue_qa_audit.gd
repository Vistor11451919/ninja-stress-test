extends GutTest
## QA 审计边界测试：RoomBase 极端几何 / ContentPlacer 空输入 / RunManager 非法调用 / FloorGenerator 兜底


# ── RoomBase 极端几何 ──

func test_room_base_null_template_does_not_crash():
	var base := RoomBase.new()
	base.template = null
	add_child_autofree(base)
	await get_tree().physics_frame
	assert_true(true, "template=null 时不应崩溃")


func test_room_base_narrow_room_does_not_crash():
	var base := RoomBase.new()
	var template := TemplateLibrary.make_default(RoomTemplate.RoomType.COMBAT)
	template.room_rect = Rect2(0, 96, 48, 624)
	base.template = template
	add_child_autofree(base)
	await get_tree().physics_frame
	assert_gt(base.get_child_count(), 0, "极窄房间也应生成几何")


func test_room_base_wide_tall_room_does_not_crash():
	var base := RoomBase.new()
	var template := TemplateLibrary.make_default(RoomTemplate.RoomType.BOSS)
	template.room_rect = Rect2(0, 0, 4096, 4096)
	template.platforms = [Rect2(100, 200, 3000, 32), Rect2(500, 3000, 32, 1000)]
	base.template = template
	add_child_autofree(base)
	await get_tree().physics_frame
	assert_gt(base.get_child_count(), 0, "超大房间也应生成几何")


func test_room_base_no_door_variant():
	var base := RoomBase.new()
	var template := TemplateLibrary.make_default(RoomTemplate.RoomType.START)
	template.has_left_door = false
	template.has_right_door = false
	base.template = template
	add_child_autofree(base)
	await get_tree().physics_frame
	var names: Array[String] = []
	for child in base.get_children():
		names.append(child.name)
	assert_true(names.has("LeftWall"), "无左门时应生成左墙")
	assert_true(names.has("RightWall"), "无右门时应生成右墙")
	assert_null(base.exit_door, "无右门时不应生成出口触发器")


# ── ContentPlacer 空输入与极端楼层 ──

func test_content_placer_empty_graph_no_crash():
	var graph := LevelGraph.new()
	ContentPlacer.new().fill(graph, 1)
	assert_true(true, "空图填充不应崩溃")


func test_content_placer_null_instanced_node_no_crash():
	var graph := LevelGraph.new()
	var room := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.COMBAT), Vector2i.ZERO)
	room.instanced_node = null
	ContentPlacer.new().fill(graph, 1)
	assert_true(true, "null instanced_node 不应崩溃")


func test_content_placer_extreme_floors_no_crash():
	for floor in [-5, 0, 9999]:
		var graph := FloorGenerator.new().generate_floor(42, floor)
		var root := Node2D.new()
		add_child_autofree(root)
		RoomPlacer.new().place(graph, root)
		ContentPlacer.new().fill(graph, floor)
		assert_not_null(graph.get_start(), "floor=%d 应有起点" % floor)
		assert_not_null(graph.get_boss(), "floor=%d 应有 Boss 房" % floor)


# ── RunManager 非法/边界调用 ──

func test_run_manager_next_floor_before_start():
	var mgr := RunManager.new()
	add_child_autofree(mgr)
	mgr.next_floor()
	assert_eq(mgr.current_floor, 2, "未显式 start_run 时也应能推进")
	assert_false(mgr.is_finished)


func test_run_manager_negative_currency_operations():
	var mgr := RunManager.new()
	add_child_autofree(mgr)
	mgr.start_run(1)
	mgr.add_currency(-50)
	assert_eq(mgr.currency, 0, "负数货币不应入账")
	assert_false(mgr.spend_currency(-1), "负消费应拒绝")
	assert_false(mgr.spend_currency(1), "余额不足应拒绝")


func test_run_manager_restart_clears_all_state():
	var mgr := RunManager.new()
	add_child_autofree(mgr)
	mgr.start_run(1)
	mgr.add_currency(77)
	mgr.next_floor()
	mgr.finish_run(true)
	mgr.start_run(9)
	assert_false(mgr.is_finished)
	assert_eq(mgr.currency, 0)
	assert_eq(mgr.current_floor, 1)
	assert_false(mgr.won, "重开应清空胜负状态")


func test_run_manager_finish_then_next_floor_noop():
	var mgr := RunManager.new()
	add_child_autofree(mgr)
	mgr.start_run(1)
	mgr.finish_run(false)
	var floor_before := mgr.current_floor
	mgr.next_floor()
	assert_eq(mgr.current_floor, floor_before, "已结束的局不应再推进楼层")
	assert_false(mgr.spend_currency(0), "0 消费应拒绝")


# ── FloorGenerator 兜底与极端参数 ──

func test_floor_gen_max_attempts_zero_falls_back_to_linear():
	var cfg := FloorGenConfig.new()
	cfg.max_attempts = 0
	var graph := FloorGenerator.new().generate_floor(123, 2, cfg)
	assert_not_null(graph.get_start())
	assert_not_null(graph.get_boss())
	var reachable := graph.reachable_from(graph.get_start())
	assert_eq(reachable.size(), graph.get_rooms().size(), "线性兜底应全连通")


func test_floor_gen_extreme_floors_valid():
	for floor in [-10, 0, 100000]:
		var cfg := FloorGenConfig.default_for_floor(floor)
		var graph := FloorGenerator.new().generate_floor(7, floor, cfg)
		assert_not_null(graph.get_start(), "floor=%d 应有起点" % floor)
		assert_not_null(graph.get_boss(), "floor=%d 应有 Boss" % floor)
		var reachable := graph.reachable_from(graph.get_start())
		assert_eq(reachable.size(), graph.get_rooms().size(), "floor=%d 应全连通" % floor)


func test_floor_gen_branch_chance_zero_and_one():
	for chance in [0.0, 1.0]:
		var cfg := FloorGenConfig.new()
		cfg.branch_chance = chance
		cfg.max_attempts = 12
		var graph := FloorGenerator.new().generate_floor(2026, 2, cfg)
		assert_not_null(graph.get_start())
		assert_not_null(graph.get_boss())
		var problems := FloorValidator.check(graph, cfg)
		assert_eq(problems.size(), 0, "branch_chance=%f 应通过校验" % chance)


func test_floor_gen_empty_side_types_no_crash():
	var cfg := FloorGenConfig.new()
	cfg.side_room_types = []
	cfg.max_attempts = 12
	var graph := FloorGenerator.new().generate_floor(99, 3, cfg)
	assert_not_null(graph.get_start())
	assert_not_null(graph.get_boss())
	var reachable := graph.reachable_from(graph.get_start())
	assert_eq(reachable.size(), graph.get_rooms().size(), "空支线池也应全连通")


func test_config_sanitize_clamps_boundaries():
	var cfg := FloorGenConfig.new()
	cfg.min_main_rooms = 100
	cfg.max_main_rooms = 1
	cfg.branch_chance = 5.0
	cfg.max_attempts = -3
	cfg.side_room_types = []
	cfg.sanitize()
	assert_eq(cfg.max_main_rooms, cfg.min_main_rooms, "max 不应小于 min")
	assert_eq(cfg.branch_chance, 1.0, "概率应钳到 1")
	assert_eq(cfg.max_attempts, 0, "尝试次数应钳到 0")
	assert_false(cfg.guarantee_rest, "空支线池不应保底休息房")
	assert_false(cfg.guarantee_treasure, "空支线池不应保底宝箱房")


func test_floor_validator_detects_isolated_room():
	var graph := LevelGraph.new()
	var start := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.START), Vector2i.ZERO)
	graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.COMBAT), Vector2i(5, 0))
	var problems := FloorValidator.check(graph, FloorGenConfig.new())
	assert_true(problems.size() > 0, "孤立房间应被校验器检出")
	assert_false(graph.reachable_from(start).size() == graph.get_rooms().size())

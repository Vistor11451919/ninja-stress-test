extends GutTest
## M2 测试：图生成不变量 + 边界值 + 校验器 + 调试查看器


func _snapshot(graph: LevelGraph) -> Array:
	var out: Array = []
	for room in graph.get_rooms():
		var neighbors := room.neighbor_ids.duplicate()
		neighbors.sort()
		out.append([room.template.template_name, room.grid_pos, neighbors])
	return out


func _count_type(graph: LevelGraph, room_type: RoomTemplate.RoomType) -> int:
	var n := 0
	for room in graph.get_rooms():
		if room.template.room_type == room_type:
			n += 1
	return n


func _count_branch(graph: LevelGraph) -> int:
	var n := 0
	for room in graph.get_rooms():
		match room.template.room_type:
			RoomTemplate.RoomType.TREASURE, RoomTemplate.RoomType.SHOP, RoomTemplate.RoomType.REST, RoomTemplate.RoomType.EVENT:
				n += 1
	return n


func _main_path(graph: LevelGraph) -> Array:
	var start := graph.get_start()
	if start == null:
		return []
	var path: Array = [start]
	var visited := {start.id: true}
	var current := start
	while true:
		var next_room: LevelGraph.RoomNode = null
		for neighbor in graph.get_neighbors(current):
			if visited.has(neighbor.id):
				continue
			match neighbor.template.room_type:
				RoomTemplate.RoomType.START, RoomTemplate.RoomType.COMBAT, RoomTemplate.RoomType.ELITE, RoomTemplate.RoomType.BOSS:
					next_room = neighbor
					break
		if next_room == null:
			break
		path.append(next_room)
		visited[next_room.id] = true
		current = next_room
	return path


func _has_error(errors: Array, keyword: String) -> bool:
	for error in errors:
		if str(error).contains(keyword):
			return true
	return false


func test_default_floor_has_no_validation_errors():
	for floor in [1, 2, 3]:
		var graph := FloorGenerator.new().generate_floor(12345, floor)
		var errors := FloorValidator.check(graph, FloorGenConfig.default_for_floor(floor))
		assert_eq(errors, [], "楼层 %d 不应有校验错误: %s" % [floor, " | ".join(errors)])


func test_many_seeds_all_floors_valid():
	for floor in [1, 2, 3]:
		for seed in range(40):
			var graph := FloorGenerator.new().generate_floor(seed + 1000, floor)
			var errors := FloorValidator.check(graph, FloorGenConfig.default_for_floor(floor))
			assert_eq(errors, [], "seed=%d floor=%d: %s" % [seed, floor, " | ".join(errors)])


func test_all_rooms_reachable_for_many_seeds():
	for seed in range(60):
		var graph := FloorGenerator.new().generate_floor(seed, 2)
		var reachable := graph.reachable_from(graph.get_start())
		assert_eq(reachable.size(), graph.get_rooms().size(), "seed=%d 存在不可达房间" % seed)


func test_exactly_one_start_and_one_boss():
	for seed in range(50):
		var graph := FloorGenerator.new().generate_floor(seed, 1)
		assert_eq(_count_type(graph, RoomTemplate.RoomType.START), 1, "seed=%d START" % seed)
		assert_eq(_count_type(graph, RoomTemplate.RoomType.BOSS), 1, "seed=%d BOSS" % seed)


func test_no_overlapping_grid_cells():
	for seed in range(50):
		var graph := FloorGenerator.new().generate_floor(seed, 3)
		var cells := {}
		for room in graph.get_rooms():
			assert_false(cells.has(room.grid_pos), "seed=%d 网格重叠 %s" % [seed, room.grid_pos])
			cells[room.grid_pos] = true


func test_main_path_starts_with_start_ends_with_boss():
	for seed in range(30):
		var graph := FloorGenerator.new().generate_floor(seed, 2)
		var path := _main_path(graph)
		assert_eq(path[0].template.room_type, RoomTemplate.RoomType.START, "seed=%d 主线应以 START 开头" % seed)
		assert_eq(path[-1].template.room_type, RoomTemplate.RoomType.BOSS, "seed=%d 主线应以 BOSS 结尾" % seed)
		for room in path:
			match room.template.room_type:
				RoomTemplate.RoomType.TREASURE, RoomTemplate.RoomType.SHOP, RoomTemplate.RoomType.REST, RoomTemplate.RoomType.EVENT:
					assert_true(false, "seed=%d 主线出现支线房间 %s" % [seed, room.template.template_name])


func test_branch_rooms_are_pass_through():
	for seed in range(30):
		var graph := FloorGenerator.new().generate_floor(seed, 1)
		for room in graph.get_rooms():
			if room.template.room_type in [RoomTemplate.RoomType.TREASURE, RoomTemplate.RoomType.SHOP, RoomTemplate.RoomType.REST, RoomTemplate.RoomType.EVENT]:
				assert_eq(room.neighbor_ids.size(), 2, "seed=%d 特殊房 %s 应为过路房（两侧连通）" % [seed, room.template.template_name])


func test_all_rooms_are_horizontally_walkable_by_doors():
	## 结构级可通行性：任何右侧存在房间的房都必须有右门（特殊房已改为过路房）
	for seed in range(20):
		var graph := FloorGenerator.new().generate_floor(seed, 2)
		var rooms := graph.get_rooms()
		for room in rooms:
			var has_right_room := false
			for other in rooms:
				if other.grid_pos == room.grid_pos + Vector2i(1, 0):
					has_right_room = true
					break
			if has_right_room:
				assert_true(room.template.has_right_door, "seed=%d %s 右侧有房间但右门关闭" % [seed, room.template.template_name])


func test_no_empty_gaps_between_main_rooms():
	## 主房之间的空隙必须被过道房/特殊房填满，防止玩家掉出世界
	for seed in range(20):
		var graph := FloorGenerator.new().generate_floor(seed, 1)
		var rooms := graph.get_rooms()
		var main_grids := {}
		for room in rooms:
			match room.template.room_type:
				RoomTemplate.RoomType.START, RoomTemplate.RoomType.COMBAT, RoomTemplate.RoomType.ELITE, RoomTemplate.RoomType.BOSS:
					main_grids[room.grid_pos] = true
		for grid_pos in main_grids:
			if main_grids.has(grid_pos + Vector2i(2, 0)):
				var gap: Vector2i = grid_pos + Vector2i(1, 0)
				var filled := false
				for room in rooms:
					if room.grid_pos == gap:
						filled = true
						break
				assert_true(filled, "seed=%d 主路径空隙 %s 未填充" % [seed, gap])


func test_boss_room_has_no_room_to_the_right():
	for seed in range(30):
		var graph := FloorGenerator.new().generate_floor(seed, 2)
		var boss := graph.get_boss()
		assert_gt(boss.neighbor_ids.size(), 0, "seed=%d Boss 房应有入口" % seed)
		for neighbor in graph.get_neighbors(boss):
			assert_lt(neighbor.grid_pos.x, boss.grid_pos.x, "seed=%d Boss 右侧不应有房间" % seed)


func test_branch_chance_zero_yields_no_branches():
	var cfg := FloorGenConfig.default_for_floor(1)
	cfg.branch_chance = 0.0
	var graph := FloorGenerator.new().generate_floor(99, 1, cfg)
	assert_eq(_count_branch(graph), 0, "branch_chance=0 不应有支线")


func test_branch_chance_one_yields_max_branches():
	var cfg := FloorGenConfig.default_for_floor(1)
	cfg.branch_chance = 1.0
	var graph := FloorGenerator.new().generate_floor(99, 1, cfg)
	var main_count := _main_path(graph).size()
	assert_eq(_count_branch(graph), main_count - 1, "branch_chance=1 应有主线数-1 条支线")


func test_empty_side_types_yields_no_branches():
	var cfg := FloorGenConfig.default_for_floor(1)
	cfg.side_room_types = []
	var graph := FloorGenerator.new().generate_floor(99, 1, cfg)
	assert_eq(_count_branch(graph), 0, "空支线类型池不应有支线")


func test_min_main_rooms_respected():
	var cfg := FloorGenConfig.default_for_floor(1)
	cfg.min_main_rooms = 2
	cfg.max_main_rooms = 2
	cfg.branch_chance = 0.0
	var graph := FloorGenerator.new().generate_floor(99, 1, cfg)
	assert_eq(_main_path(graph).size(), 2, "主线房间数应为 2")


func test_max_main_rooms_respected():
	var cfg := FloorGenConfig.default_for_floor(1)
	cfg.min_main_rooms = 6
	cfg.max_main_rooms = 6
	cfg.branch_chance = 0.0
	var graph := FloorGenerator.new().generate_floor(99, 1, cfg)
	assert_eq(_main_path(graph).size(), 6, "主线房间数应为 6")


func test_negative_floor_uses_floor_one_defaults():
	var graph := FloorGenerator.new().generate_floor(1, -5)
	var main_count := _main_path(graph).size()
	assert_true(main_count >= 4 and main_count <= 6, "负楼层应按楼层 1 参数生成，实际主线 %d" % main_count)
	assert_eq(FloorValidator.check(graph, FloorGenConfig.default_for_floor(-5)), [])


func test_large_floor_clamps_to_floor_three():
	var graph := FloorGenerator.new().generate_floor(1, 99)
	var main_count := _main_path(graph).size()
	assert_true(main_count >= 6 and main_count <= 8, "超大楼层应按楼层 3 参数生成，实际主线 %d" % main_count)
	assert_eq(FloorValidator.check(graph, FloorGenConfig.default_for_floor(99)), [])


func test_extreme_seeds_do_not_crash():
	var seeds := [0, 1, -1, 9223372036854775807, -9223372036854775807 - 1]
	for seed in seeds:
		var graph := FloorGenerator.new().generate_floor(seed, 1)
		assert_eq(FloorValidator.check(graph, FloorGenConfig.default_for_floor(1)), [], "极端种子 %d 应有效" % seed)


func test_same_seed_same_structure_for_all_floors():
	for floor in [1, 2, 3]:
		var a := FloorGenerator.new().generate_floor(777, floor)
		var b := FloorGenerator.new().generate_floor(777, floor)
		assert_eq(_snapshot(a), _snapshot(b), "seed=777 floor=%d 两次生成应一致" % floor)


func test_max_attempts_zero_returns_linear_fallback():
	var cfg := FloorGenConfig.default_for_floor(1)
	cfg.max_attempts = 0
	var generator := FloorGenerator.new()
	var graph := generator.generate_floor(1, 1, cfg)
	assert_eq(graph.get_rooms().size(), 5, "兜底应为 5 间线性房")
	assert_eq(graph.get_start().template.room_type, RoomTemplate.RoomType.START)
	assert_eq(graph.get_boss().template.room_type, RoomTemplate.RoomType.BOSS)
	assert_ne(generator.last_warning, "", "兜底应记录 warning")


func test_config_sanitize_clamps_boundaries():
	var cfg := FloorGenConfig.new()
	cfg.min_main_rooms = 1
	cfg.max_main_rooms = 1
	cfg.branch_chance = 2.0
	cfg.max_attempts = -3
	cfg.sanitize()
	assert_eq(cfg.min_main_rooms, 2, "min_main_rooms 应至少为 2")
	assert_eq(cfg.max_main_rooms, 2, "max_main_rooms 应不小于 min")
	assert_eq(cfg.branch_chance, 1.0, "branch_chance 应限制在 0..1")
	assert_eq(cfg.max_attempts, 0, "max_attempts 应至少为 0")


func test_pick_template_elite_weight_zero_on_floor_one():
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	assert_null(TemplateLibrary.pick_template(RoomTemplate.RoomType.ELITE, 1, rng), "楼层 1 不应出现精英模板")
	assert_not_null(TemplateLibrary.pick_template(RoomTemplate.RoomType.ELITE, 2, rng), "楼层 2 应可出精英模板")


func test_pick_template_deterministic_with_same_rng_seed():
	var a := RandomNumberGenerator.new()
	a.seed = 123
	var b := RandomNumberGenerator.new()
	b.seed = 123
	for i in range(10):
		var ta := TemplateLibrary.pick_template(RoomTemplate.RoomType.COMBAT, 2, a)
		var tb := TemplateLibrary.pick_template(RoomTemplate.RoomType.COMBAT, 2, b)
		assert_eq(ta.template_name, tb.template_name, "第 %d 次抽取应一致" % i)


func test_validator_detects_disconnected_graph():
	var graph := LevelGraph.new()
	graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.START), Vector2i.ZERO)
	graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.BOSS), Vector2i(2, 0))
	var errors := FloorValidator.check(graph, null)
	assert_true(_has_error(errors, "不可达"), "应检测到不可达房间")


func test_validator_detects_duplicate_cells():
	var graph := LevelGraph.new()
	var a := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.START), Vector2i.ZERO)
	var b := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.BOSS), Vector2i.ZERO)
	graph.connect_rooms(a, b)
	var errors := FloorValidator.check(graph, null)
	assert_true(_has_error(errors, "重叠"), "应检测到网格重叠")


func test_validator_detects_missing_start():
	var graph := LevelGraph.new()
	graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.BOSS), Vector2i.ZERO)
	var errors := FloorValidator.check(graph, null)
	assert_true(_has_error(errors, "START"), "应检测到缺少 START")


func test_level_graph_connect_is_idempotent():
	var graph := LevelGraph.new()
	var a := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.START), Vector2i.ZERO)
	var b := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.BOSS), Vector2i(1, 0))
	graph.connect_rooms(a, b)
	graph.connect_rooms(a, b)
	assert_eq(a.neighbor_ids.size(), 1, "重复连接不应产生重复边")
	assert_eq(b.neighbor_ids.size(), 1)


func test_level_graph_empty_get_start_returns_null():
	assert_null(LevelGraph.new().get_start())


func test_placer_positions_match_grid():
	var graph := FloorGenerator.new().generate_floor(42, 2)
	var root := Node2D.new()
	add_child_autofree(root)
	RoomPlacer.new().place(graph, root)
	for room in graph.get_rooms():
		var expected := Vector2(
			room.grid_pos.x * room.template.room_rect.size.x,
			room.grid_pos.y * room.template.room_rect.size.y
		)
		assert_almost_eq(room.position.x, expected.x, 0.01, "%s x 坐标" % room.template.template_name)
		assert_almost_eq(room.position.y, expected.y, 0.01, "%s y 坐标" % room.template.template_name)


func test_placer_same_seed_same_positions():
	var root_a := Node2D.new()
	var root_b := Node2D.new()
	add_child_autofree(root_a)
	add_child_autofree(root_b)
	var graph_a := FloorGenerator.new().generate_floor(555, 3)
	var graph_b := FloorGenerator.new().generate_floor(555, 3)
	RoomPlacer.new().place(graph_a, root_a)
	RoomPlacer.new().place(graph_b, root_b)
	var pos_a := []
	var pos_b := []
	for room in graph_a.get_rooms():
		pos_a.append(room.position)
	for room in graph_b.get_rooms():
		pos_b.append(room.position)
	assert_eq(pos_a, pos_b, "同种子两次摆放坐标应一致")


func test_content_placer_enemies_only_in_combat_rooms():
	var graph := FloorGenerator.new().generate_floor(2026, 1)
	var root := Node2D.new()
	add_child_autofree(root)
	RoomPlacer.new().place(graph, root)
	ContentPlacer.new().fill(graph, 1)
	await get_tree().physics_frame
	for room in graph.get_rooms():
		var enemies := 0
		for child in room.instanced_node.get_children():
			if child is EnemyBase and not child is BossBase:
				enemies += 1
		match room.template.room_type:
			RoomTemplate.RoomType.COMBAT, RoomTemplate.RoomType.ELITE:
				assert_gt(enemies, 0, "%s 应有敌人" % room.template.template_name)
			RoomTemplate.RoomType.BOSS:
				assert_eq(enemies, 0, "Boss 房不应有普通敌人")
			_:
				assert_eq(enemies, 0, "%s 不应有敌人" % room.template.template_name)


func test_content_placer_spawns_exactly_one_boss():
	var graph := FloorGenerator.new().generate_floor(7, 1)
	var root := Node2D.new()
	add_child_autofree(root)
	RoomPlacer.new().place(graph, root)
	ContentPlacer.new().fill(graph, 1)
	await get_tree().physics_frame
	var boss_count := 0
	for room in graph.get_rooms():
		for child in room.instanced_node.get_children():
			if child is BossBase:
				boss_count += 1
	assert_eq(boss_count, 1, "每层应恰好 1 个 Boss")


func test_content_placer_enemy_pool_scales_by_floor():
	for floor in [1, 3]:
		var graph := FloorGenerator.new().generate_floor(88, floor)
		var root := Node2D.new()
		add_child_autofree(root)
		RoomPlacer.new().place(graph, root)
		ContentPlacer.new().fill(graph, floor)
		await get_tree().physics_frame
		var allowed: Array[String] = []
		if floor <= 1:
			allowed = ["soldier", "kodama"]
		else:
			allowed = ["oni", "fumiko", "necromancer"]
		for room in graph.get_rooms():
			for child in room.instanced_node.get_children():
				if child is EnemyBase and not child is BossBase:
					assert_true(allowed.has(child.config.enemy_id), "楼层 %d 敌人 %s 不在池内" % [floor, child.config.enemy_id])


func test_debug_map_viewer_refresh_and_toggle():
	var viewer := DebugMapViewer.new()
	add_child_autofree(viewer)
	var graph := FloorGenerator.new().generate_floor(5, 1)
	viewer.refresh(graph)
	await get_tree().process_frame
	assert_eq(viewer.graph, graph, "查看器应持有最新图")
	viewer.visible = false
	assert_false(viewer.visible, "查看器应可隐藏")

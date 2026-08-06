extends GutTest
## M1 测试：线性楼层生成、房间实例化与内容填充（保留线性生成器回归）


func _room_snapshot(graph: LevelGraph) -> Array:
	var out: Array = []
	for room in graph.get_rooms():
		out.append([room.template.template_name, room.grid_pos, room.template.enemy_spawn_points.size()])
	return out


func test_linear_floor_has_expected_rooms():
	var graph := FloorGenerator.new().generate_linear_floor(12345, 1)
	assert_eq(graph.get_rooms().size(), 5, "M1 楼层应有 5 间房")
	assert_eq(graph.get_start().template.room_type, RoomTemplate.RoomType.START)
	assert_eq(graph.get_boss().template.room_type, RoomTemplate.RoomType.BOSS)


func test_all_rooms_reachable_from_start():
	var graph := FloorGenerator.new().generate_linear_floor(7, 1)
	var reachable := graph.reachable_from(graph.get_start())
	assert_eq(reachable.size(), graph.get_rooms().size(), "所有房间都应从起点可达")


func test_same_seed_generates_same_structure():
	var a := FloorGenerator.new().generate_linear_floor(42, 2)
	var b := FloorGenerator.new().generate_linear_floor(42, 2)
	assert_eq(_room_snapshot(a), _room_snapshot(b))


func test_room_base_builds_floor_walls_and_door():
	var base := RoomBase.new()
	base.template = TemplateLibrary.build_floor_templates(1)[0]
	add_child_autofree(base)
	await get_tree().physics_frame
	var names: Array[String] = []
	for child in base.get_children():
		names.append(child.name)
	assert_true(names.has("Floor"), "起点房应有地板")
	assert_true(names.has("LeftWall"), "起点房左侧应为封闭墙")
	assert_true(names.has("RightWallTop"), "起点房右侧应有门洞上墙")
	assert_false(names.has("RightWallBottom"), "门洞应通到地面（不应有下墙）")
	assert_not_null(base.exit_door, "起点房应有出口门触发器")


func test_player_walks_through_door_between_rooms():
	var graph := LevelGraph.new()
	var start := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.START), Vector2i.ZERO)
	var combat := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.COMBAT), Vector2i(1, 0))
	graph.connect_rooms(start, combat)
	var root := Node2D.new()
	add_child_autofree(root)
	RoomPlacer.new().place(graph, root)
	var player := preload("res://scenes/player/player.tscn").instantiate()
	root.add_child(player)
	player.global_position = Vector2(1150, 640)
	for i in range(150):
		player.velocity.x = 200.0
		await get_tree().physics_frame
	assert_gt(player.global_position.x, 1320.0, "玩家应能穿过门洞进入第二间房")


func test_placer_positions_rooms_side_by_side():
	var graph := FloorGenerator.new().generate_linear_floor(99, 1)
	var root := Node2D.new()
	add_child_autofree(root)
	RoomPlacer.new().place(graph, root)
	var rooms := graph.get_rooms()
	assert_eq(rooms.size(), 5)
	assert_almost_eq(rooms[1].position.x, rooms[0].position.x + rooms[0].template.room_rect.size.x, 0.01)
	for room in rooms:
		assert_not_null(room.instanced_node, "%s 应已实例化" % room.template.template_name)


func test_content_placer_spawns_enemies_and_boss():
	var graph := FloorGenerator.new().generate_linear_floor(2026, 1)
	var root := Node2D.new()
	add_child_autofree(root)
	RoomPlacer.new().place(graph, root)
	ContentPlacer.new().fill(graph, 1)
	await get_tree().physics_frame
	var enemy_count := 0
	var boss_count := 0
	for room in graph.get_rooms():
		for child in room.instanced_node.get_children():
			if child is BossBase:
				boss_count += 1
			elif child is EnemyBase:
				enemy_count += 1
	assert_gt(enemy_count, 0, "战斗房应生成敌人")
	assert_eq(boss_count, 1, "Boss 房应生成 1 个 Boss")

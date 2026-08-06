class_name FloorValidator
extends RefCounted
## 图生成不变量校验 — 返回错误列表，空数组 = 通过


static func check(graph: LevelGraph, config: FloorGenConfig = null) -> Array[String]:
	var errors: Array[String] = []
	if graph == null:
		errors.append("graph 为空")
		return errors
	var rooms := graph.get_rooms()
	if rooms.is_empty():
		errors.append("没有房间")
		return errors

	var start_count := _count_type(graph, RoomTemplate.RoomType.START)
	var boss_count := _count_type(graph, RoomTemplate.RoomType.BOSS)
	if start_count != 1:
		errors.append("START 数量应为 1，实际 %d" % start_count)
	if boss_count != 1:
		errors.append("BOSS 数量应为 1，实际 %d" % boss_count)

	var start := graph.get_start()
	if start != null:
		var reachable := graph.reachable_from(start)
		if reachable.size() != rooms.size():
			errors.append("存在不可达房间: %d/%d" % [rooms.size() - reachable.size(), rooms.size()])

	var cells := {}
	var main_grids := {}
	for room in rooms:
		if cells.has(room.grid_pos):
			errors.append("网格重叠: %s" % room.grid_pos)
		cells[room.grid_pos] = true
		match room.template.room_type:
			RoomTemplate.RoomType.START, RoomTemplate.RoomType.COMBAT, RoomTemplate.RoomType.ELITE, RoomTemplate.RoomType.BOSS:
				main_grids[room.grid_pos] = true
		if room.neighbor_ids.is_empty():
			errors.append("孤立房间: %s" % room.template.template_name)

	# 主路径空隙检查：主房右侧 +2 格是另一间主房时，+1 格必须存在（防虚空）
	for grid_pos in main_grids:
		if main_grids.has(grid_pos + Vector2i(2, 0)) and not cells.has(grid_pos + Vector2i(1, 0)):
			errors.append("主路径空隙: %s 与 %s 之间无房间" % [grid_pos, grid_pos + Vector2i(2, 0)])

	if config != null:
		var main_count := _count_main(graph)
		if main_count < config.min_main_rooms:
			errors.append("主线房间过少: %d < %d" % [main_count, config.min_main_rooms])
		if main_count > config.max_main_rooms:
			errors.append("主线房间过多: %d > %d" % [main_count, config.max_main_rooms])
		var branch_count := _count_branch(graph)
		if branch_count > maxi(main_count - 1, 0):
			errors.append("支线过多: %d" % branch_count)
	return errors


static func _count_type(graph: LevelGraph, room_type: RoomTemplate.RoomType) -> int:
	var n := 0
	for room in graph.get_rooms():
		if room.template.room_type == room_type:
			n += 1
	return n


static func _count_main(graph: LevelGraph) -> int:
	var n := 0
	for room in graph.get_rooms():
		match room.template.room_type:
			RoomTemplate.RoomType.START, RoomTemplate.RoomType.COMBAT, RoomTemplate.RoomType.ELITE, RoomTemplate.RoomType.BOSS:
				n += 1
	return n


static func _count_branch(graph: LevelGraph) -> int:
	var n := 0
	for room in graph.get_rooms():
		match room.template.room_type:
			RoomTemplate.RoomType.TREASURE, RoomTemplate.RoomType.SHOP, RoomTemplate.RoomType.REST, RoomTemplate.RoomType.EVENT:
				n += 1
	return n

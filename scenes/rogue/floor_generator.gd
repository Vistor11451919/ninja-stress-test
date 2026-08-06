class_name FloorGenerator
extends RefCounted
## M3：图生成 — 主路径（起点→战斗/精英→Boss）+ 支线 + 保底规则

var rng := RandomNumberGenerator.new()
var last_warning: String = ""


func generate_floor(p_seed: int, floor: int, config: FloorGenConfig = null) -> LevelGraph:
	var cfg := (config if config != null else FloorGenConfig.default_for_floor(floor)).sanitize()
	if cfg.max_attempts <= 0:
		last_warning = "max_attempts=0，直接使用线性兜底"
		return generate_linear_floor(p_seed, floor)
	for attempt in range(cfg.max_attempts):
		rng.seed = hash("%d:%d" % [p_seed, attempt])
		var graph := _generate_attempt(floor, cfg)
		if FloorValidator.check(graph, cfg).is_empty():
			return graph
	last_warning = "图生成连续失败 %d 次，使用线性兜底" % cfg.max_attempts
	return generate_linear_floor(p_seed, floor)


func generate_linear_floor(p_seed: int, floor: int) -> LevelGraph:
	rng.seed = p_seed
	var graph := LevelGraph.new()
	var templates := TemplateLibrary.build_floor_templates(floor)
	var previous: LevelGraph.RoomNode = null
	for i in range(templates.size()):
		var room := graph.add_room(templates[i], Vector2i(i, 0))
		if previous != null:
			graph.connect_rooms(previous, room)
		previous = room
	return graph


func _generate_attempt(floor: int, cfg: FloorGenConfig) -> LevelGraph:
	var graph := LevelGraph.new()
	var main_count := rng.randi_range(cfg.min_main_rooms, cfg.max_main_rooms)
	var previous: LevelGraph.RoomNode = null
	for i in range(main_count):
		var is_first := i == 0
		var is_last := i == main_count - 1
		var template := _pick_main_template(is_first, is_last, floor)
		var room := graph.add_room(template, Vector2i(i * 2, 0))
		if previous != null:
			graph.connect_rooms(previous, room)
		previous = room
	_attach_guaranteed_branches(graph, floor, cfg)
	_attach_branches(graph, floor, cfg)
	_fill_gaps(graph)
	_apply_guarantees(graph, floor, cfg)
	return graph


func _pick_main_template(is_first: bool, is_last: bool, floor: int) -> RoomTemplate:
	var room_type: RoomTemplate.RoomType
	if is_first:
		room_type = RoomTemplate.RoomType.START
	elif is_last:
		room_type = RoomTemplate.RoomType.BOSS
	else:
		room_type = RoomTemplate.RoomType.COMBAT
		if floor >= 2 and rng.randf() < 0.2:
			room_type = RoomTemplate.RoomType.ELITE
	var template := TemplateLibrary.pick_template(room_type, floor, rng)
	return template if template != null else TemplateLibrary.make_default(room_type)


func _attach_branches(graph: LevelGraph, floor: int, cfg: FloorGenConfig) -> void:
	if cfg.side_room_types.is_empty():
		return
	for room in graph.get_rooms():
		if room.template.room_type == RoomTemplate.RoomType.BOSS:
			continue
		if rng.randf() > cfg.branch_chance:
			continue
		var side_cell := room.grid_pos + Vector2i(1, 0)
		if _cell_taken(graph, side_cell):
			continue
		var side_type: RoomTemplate.RoomType = cfg.side_room_types[rng.randi_range(0, cfg.side_room_types.size() - 1)]
		var template := TemplateLibrary.pick_template(side_type, floor, rng)
		if template == null:
			continue
		var side := graph.add_room(template, side_cell)
		graph.connect_rooms(room, side)
		_connect_to_next_main(graph, side, side_cell)


func _attach_guaranteed_branches(graph: LevelGraph, floor: int, cfg: FloorGenConfig) -> void:
	if cfg.guarantee_treasure and not _has_type(graph, RoomTemplate.RoomType.TREASURE):
		_guarantee_branch(graph, floor, cfg, RoomTemplate.RoomType.TREASURE, true)
	if cfg.guarantee_rest and not _has_type(graph, RoomTemplate.RoomType.REST):
		_guarantee_branch(graph, floor, cfg, RoomTemplate.RoomType.REST, false)


func _apply_guarantees(graph: LevelGraph, floor: int, cfg: FloorGenConfig) -> void:
	if cfg.guarantee_rest and not _has_type(graph, RoomTemplate.RoomType.REST):
		_guarantee_branch(graph, floor, cfg, RoomTemplate.RoomType.REST, false)
	if cfg.guarantee_treasure and not _has_type(graph, RoomTemplate.RoomType.TREASURE):
		_guarantee_branch(graph, floor, cfg, RoomTemplate.RoomType.TREASURE, true)
	if cfg.guarantee_elite and floor >= 2 and not _has_type(graph, RoomTemplate.RoomType.ELITE):
		_guarantee_elite_room(graph, floor)


func _guarantee_branch(
	graph: LevelGraph,
	floor: int,
	cfg: FloorGenConfig,
	room_type: RoomTemplate.RoomType,
	prefer_before_boss: bool
) -> bool:
	if not cfg.side_room_types.has(room_type):
		return false
	var candidates: Array[LevelGraph.RoomNode] = []
	if prefer_before_boss:
		var before_boss := _room_before_boss(graph)
		if before_boss != null and not _cell_taken(graph, before_boss.grid_pos + Vector2i(1, 0)):
			candidates.append(before_boss)
	for room in graph.get_rooms():
		if room.template.room_type == RoomTemplate.RoomType.BOSS or candidates.has(room):
			continue
		if not _cell_taken(graph, room.grid_pos + Vector2i(1, 0)):
			candidates.append(room)
	if candidates.is_empty():
		return false
	var anchor := candidates[rng.randi_range(0, candidates.size() - 1)]
	var template := TemplateLibrary.pick_template(room_type, floor, rng)
	if template == null:
		return false
	var side := graph.add_room(template, anchor.grid_pos + Vector2i(1, 0))
	graph.connect_rooms(anchor, side)
	_connect_to_next_main(graph, side, anchor.grid_pos + Vector2i(1, 0))
	return true


func _connect_to_next_main(graph: LevelGraph, side: LevelGraph.RoomNode, side_cell: Vector2i) -> void:
	## 特殊房是过路房：右侧若有下一间主房，则一并连通
	for room in graph.get_rooms():
		if room.grid_pos == side_cell + Vector2i(1, 0):
			graph.connect_rooms(side, room)
			return


func _fill_gaps(graph: LevelGraph) -> void:
	## 主路径每隔一格放一间房；空隙没有特殊房时补过道房，防止玩家掉出世界
	var rooms := graph.get_rooms()
	for room in rooms:
		if room.template.room_type == RoomTemplate.RoomType.BOSS:
			continue
		var side_cell := room.grid_pos + Vector2i(1, 0)
		if _cell_taken(graph, side_cell):
			continue
		if not _cell_taken(graph, side_cell + Vector2i(1, 0)):
			continue
		var passage := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.PASSAGE), side_cell)
		graph.connect_rooms(room, passage)
		_connect_to_next_main(graph, passage, side_cell)


func _guarantee_elite_room(graph: LevelGraph, floor: int) -> void:
	var candidates: Array[LevelGraph.RoomNode] = []
	for room in graph.get_rooms():
		if room.template.room_type == RoomTemplate.RoomType.COMBAT:
			candidates.append(room)
	if candidates.is_empty():
		return
	var room := candidates[rng.randi_range(0, candidates.size() - 1)]
	var template := TemplateLibrary.pick_template(RoomTemplate.RoomType.ELITE, floor, rng)
	if template != null:
		room.template = template


func _room_before_boss(graph: LevelGraph) -> LevelGraph.RoomNode:
	var boss := graph.get_boss()
	if boss == null:
		return null
	var neighbors := graph.get_neighbors(boss)
	return neighbors[0] if not neighbors.is_empty() else null


func _has_type(graph: LevelGraph, room_type: RoomTemplate.RoomType) -> bool:
	for room in graph.get_rooms():
		if room.template.room_type == room_type:
			return true
	return false


func _cell_taken(graph: LevelGraph, cell: Vector2i) -> bool:
	for room in graph.get_rooms():
		if room.grid_pos == cell:
			return true
	return false

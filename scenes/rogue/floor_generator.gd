class_name FloorGenerator
extends RefCounted
## M1：线性楼层生成 — 起点 → 战斗 → 战斗 → 宝箱 → Boss

var rng := RandomNumberGenerator.new()


func generate_floor(p_seed: int, floor: int) -> LevelGraph:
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

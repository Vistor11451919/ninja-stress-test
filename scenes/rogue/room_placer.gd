class_name RoomPlacer
extends RefCounted
## M1：线性排布房间 — 横向依次摆放


func place(graph: LevelGraph, parent: Node) -> void:
	var x := 0.0
	for room in graph.get_rooms():
		var base := RoomBase.new()
		base.name = "Room_%s" % room.template.template_name
		base.template = room.template
		base.position = Vector2(x, 0)
		parent.add_child(base)
		room.position = base.position
		room.instanced_node = base
		x += room.template.room_rect.size.x

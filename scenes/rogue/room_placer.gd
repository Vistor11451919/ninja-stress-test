class_name RoomPlacer
extends RefCounted
## M2：按网格坐标排布房间（每格 = 一个房间宽/高）


func place(graph: LevelGraph, parent: Node) -> void:
	for room in graph.get_rooms():
		var base := RoomBase.new()
		base.name = "Room_%s_%d_%d" % [room.template.template_name, room.grid_pos.x, room.grid_pos.y]
		base.template = room.template
		base.position = Vector2(
			room.grid_pos.x * room.template.room_rect.size.x,
			room.grid_pos.y * room.template.room_rect.size.y
		)
		parent.add_child(base)
		room.position = base.position
		room.instanced_node = base

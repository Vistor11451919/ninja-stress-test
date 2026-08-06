class_name DebugMapViewer
extends Node2D
## M2 调试地图查看器 — 绘制房间矩形、连线与类型名

var graph: LevelGraph = null


func refresh(p_graph: LevelGraph) -> void:
	graph = p_graph
	queue_redraw()


func _draw() -> void:
	if graph == null:
		return
	for room in graph.get_rooms():
		var rect := room.template.room_rect
		rect.position += room.position
		var color := _type_color(room.template.room_type)
		draw_rect(rect, Color(color, 0.15), true)
		draw_rect(rect, color, false, 3.0)
		draw_string(
			ThemeDB.fallback_font,
			rect.get_center() + Vector2(-60, 6),
			room.template.template_name,
			HORIZONTAL_ALIGNMENT_LEFT,
			120,
			14,
			Color.WHITE
		)
		for neighbor in graph.get_neighbors(room):
			var other := neighbor.template.room_rect
			other.position += neighbor.position
			draw_line(rect.get_center(), other.get_center(), Color(1, 1, 0, 0.8), 2.0)


func _type_color(room_type: RoomTemplate.RoomType) -> Color:
	match room_type:
		RoomTemplate.RoomType.START:
			return Color(0.2, 1, 0.4)
		RoomTemplate.RoomType.COMBAT:
			return Color(1, 0.5, 0.2)
		RoomTemplate.RoomType.ELITE:
			return Color(1, 0.2, 0.8)
		RoomTemplate.RoomType.TREASURE:
			return Color(1, 0.9, 0.2)
		RoomTemplate.RoomType.SHOP:
			return Color(0.3, 0.8, 1)
		RoomTemplate.RoomType.REST:
			return Color(0.3, 1, 0.6)
		RoomTemplate.RoomType.EVENT:
			return Color(0.8, 0.6, 1)
		RoomTemplate.RoomType.BOSS:
			return Color(1, 0.1, 0.1)
		_:
			return Color(0.6, 0.6, 0.6)

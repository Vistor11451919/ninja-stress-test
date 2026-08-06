class_name LevelGraph
extends RefCounted
## 房间图数据结构 — 节点 + 邻接关系

class RoomNode:
	var id: int
	var template: RoomTemplate
	var grid_pos: Vector2i
	var position: Vector2 = Vector2.ZERO
	var instanced_node: Node2D = null
	var neighbor_ids: Array[int] = []

	func _init(p_id: int, p_template: RoomTemplate, p_grid_pos: Vector2i) -> void:
		id = p_id
		template = p_template
		grid_pos = p_grid_pos


var _rooms: Array[RoomNode] = []
var _next_id: int = 0


func add_room(p_template: RoomTemplate, p_grid_pos: Vector2i) -> RoomNode:
	var room := RoomNode.new(_next_id, p_template, p_grid_pos)
	_next_id += 1
	_rooms.append(room)
	return room


func connect_rooms(a: RoomNode, b: RoomNode) -> void:
	if a.neighbor_ids.has(b.id) or b.neighbor_ids.has(a.id):
		return
	a.neighbor_ids.append(b.id)
	b.neighbor_ids.append(a.id)


func get_rooms() -> Array[RoomNode]:
	return _rooms.duplicate()


func get_start() -> RoomNode:
	for room in _rooms:
		if room.template.room_type == RoomTemplate.RoomType.START:
			return room
	return null


func get_boss() -> RoomNode:
	for room in _rooms:
		if room.template.room_type == RoomTemplate.RoomType.BOSS:
			return room
	return null


func get_neighbors(room: RoomNode) -> Array[RoomNode]:
	var out: Array[RoomNode] = []
	for neighbor_id in room.neighbor_ids:
		for candidate in _rooms:
			if candidate.id == neighbor_id:
				out.append(candidate)
				break
	return out


func reachable_from(start: RoomNode) -> Array[RoomNode]:
	var visited := {}
	var queue: Array[RoomNode] = [start]
	visited[start.id] = true
	while queue.size() > 0:
		var current: RoomNode = queue.pop_front()
		for neighbor in get_neighbors(current):
			if not visited.has(neighbor.id):
				visited[neighbor.id] = true
				queue.append(neighbor)
	var out: Array[RoomNode] = []
	for room in _rooms:
		if visited.has(room.id):
			out.append(room)
	return out

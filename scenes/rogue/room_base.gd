class_name RoomBase
extends Node2D
## M1 房间：由 RoomTemplate 数据生成地板/墙壁/平台（代码构建几何）

signal exit_door_entered(body: Node2D)

const WALL_THICKNESS := 32.0
const FLOOR_HEIGHT := 32.0
const DOOR_WIDTH := 96.0
const DOOR_HEIGHT := 220.0
const DOOR_Y_CENTER := 600.0

@export var template: RoomTemplate = null

var exit_door: Area2D = null


func _ready() -> void:
	_build_geometry()


func _build_geometry() -> void:
	if template == null:
		push_warning("RoomBase 缺少 template")
		return
	var rect := template.room_rect
	var floor_top := rect.end.y - FLOOR_HEIGHT
	_add_block(Rect2(rect.position.x, floor_top, rect.size.x, FLOOR_HEIGHT), _color_for_type(), "Floor")

	if template.has_left_door:
		_add_door_wall(Vector2(rect.position.x, rect.position.y), floor_top, "LeftWallTop", "LeftWallBottom")
	else:
		_add_block(Rect2(rect.position.x, rect.position.y, WALL_THICKNESS, floor_top - rect.position.y), Color(0.35, 0.3, 0.25), "LeftWall")

	if template.has_right_door:
		_add_door_wall(Vector2(rect.end.x - WALL_THICKNESS, rect.position.y), floor_top, "RightWallTop", "RightWallBottom")
	else:
		_add_block(Rect2(rect.end.x - WALL_THICKNESS, rect.position.y, WALL_THICKNESS, floor_top - rect.position.y), Color(0.35, 0.3, 0.25), "RightWall")

	for i in range(template.platforms.size()):
		_add_block(template.platforms[i], Color(0.45, 0.38, 0.28), "Platform%d" % i)

	if template.has_right_door:
		exit_door = _make_exit_door(rect)
		add_child(exit_door)


func _add_door_wall(start_pos: Vector2, floor_top: float, top_name: String, bottom_name: String) -> void:
	## 门洞必须通到地面，否则玩家在地面无法进入
	var door_top := maxf(DOOR_Y_CENTER - DOOR_HEIGHT / 2.0, start_pos.y)
	var door_bottom := minf(DOOR_Y_CENTER + DOOR_HEIGHT / 2.0, floor_top)
	if door_top > start_pos.y:
		_add_block(Rect2(start_pos.x, start_pos.y, WALL_THICKNESS, door_top - start_pos.y), Color(0.35, 0.3, 0.25), top_name)
	if door_bottom < floor_top:
		_add_block(Rect2(start_pos.x, door_bottom, WALL_THICKNESS, floor_top - door_bottom), Color(0.35, 0.3, 0.25), bottom_name)


func _make_exit_door(rect: Rect2) -> Area2D:
	var area := Area2D.new()
	area.name = "ExitDoor"
	area.collision_layer = 0
	area.collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(DOOR_WIDTH, DOOR_HEIGHT)
	col.shape = shape
	area.add_child(col)
	area.position = Vector2(rect.end.x - WALL_THICKNESS / 2.0, DOOR_Y_CENTER)
	area.body_entered.connect(func(body: Node2D) -> void: exit_door_entered.emit(body))
	return area


func _add_block(rect: Rect2, color: Color, block_name: String) -> void:
	var body := StaticBody2D.new()
	body.name = block_name
	body.position = rect.get_center()
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	body.add_child(col)
	var vis := ColorRect.new()
	vis.size = rect.size
	vis.position = -rect.size / 2.0
	vis.color = color
	body.add_child(vis)
	var pattern := Sprite2D.new()
	pattern.texture = _pattern_texture(block_name)
	pattern.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	pattern.scale = rect.size / 16.0
	pattern.self_modulate = Color(1, 1, 1, 0.45)
	body.add_child(pattern)
	add_child(body)


func _pattern_texture(block_name: String) -> ImageTexture:
	if block_name.begins_with("Floor"):
		return PixelArt.tile_texture("floor")
	if block_name.begins_with("Platform"):
		return PixelArt.tile_texture("platform")
	return PixelArt.tile_texture("wall")


func _color_for_type() -> Color:
	match template.room_type:
		RoomTemplate.RoomType.START:
			return Color(0.25, 0.35, 0.3)
		RoomTemplate.RoomType.BOSS:
			return Color(0.45, 0.2, 0.2)
		RoomTemplate.RoomType.TREASURE:
			return Color(0.4, 0.35, 0.2)
		RoomTemplate.RoomType.ELITE:
			return Color(0.45, 0.3, 0.4)
		_:
			return Color(0.3, 0.32, 0.38)

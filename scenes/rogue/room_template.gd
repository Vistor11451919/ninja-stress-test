class_name RoomTemplate
extends Resource
## 肉鸽房间模板 — M1 先用代码定义，M2 迁移到 .tres 资源池

enum RoomType { START, COMBAT, ELITE, TREASURE, SHOP, REST, EVENT, BOSS, PASSAGE }

@export var template_name: String = ""
@export var room_type: RoomType = RoomType.COMBAT
@export var grid_size: Vector2i = Vector2i(4, 3)
@export var room_rect: Rect2 = Rect2(0, 96, 1280, 624)
@export var start_point: Vector2 = Vector2(160, 600)
@export var boss_spawn_point: Vector2 = Vector2(640, 600)
@export var platforms: Array[Rect2] = []
@export var enemy_spawn_points: Array[Vector2] = []
@export var item_spawn_points: Array[Vector2] = []
@export var has_left_door: bool = true
@export var has_right_door: bool = true
@export var weight_by_floor: Array[int] = [1, 1, 1]
@export var difficulty_tags: Array[String] = []

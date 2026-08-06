class_name TemplateLibrary
extends RefCounted
## M1 房间模板注册表 — 线性关卡：起点 → 战斗 → 战斗 → 宝箱 → Boss

const ROOM_WIDTH := 1280.0
const ROOM_HEIGHT := 624.0
const ROOM_Y := 96.0
const FLOOR_Y := 688.0


static func build_floor_templates(_floor: int) -> Array[RoomTemplate]:
	return [
		_make_start(),
		_make_combat_a(),
		_make_combat_b(),
		_make_treasure(),
		_make_boss(),
	]


static func _make_start() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "start"
	t.room_type = RoomTemplate.RoomType.START
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.has_left_door = false
	t.start_point = Vector2(160, FLOOR_Y - 40)
	return t


static func _make_combat_a() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "combat_a"
	t.room_type = RoomTemplate.RoomType.COMBAT
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.platforms = [
		Rect2(300, 540, 220, 16),
		Rect2(760, 430, 260, 16),
	]
	t.enemy_spawn_points = [
		Vector2(520, FLOOR_Y - 40),
		Vector2(940, FLOOR_Y - 40),
	]
	return t


static func _make_combat_b() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "combat_b"
	t.room_type = RoomTemplate.RoomType.COMBAT
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.platforms = [
		Rect2(240, 500, 180, 16),
		Rect2(620, 400, 240, 16),
		Rect2(980, 520, 160, 16),
	]
	t.enemy_spawn_points = [
		Vector2(420, FLOOR_Y - 40),
		Vector2(720, FLOOR_Y - 40),
		Vector2(1080, FLOOR_Y - 40),
	]
	return t


static func _make_treasure() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "treasure"
	t.room_type = RoomTemplate.RoomType.TREASURE
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.item_spawn_points = [Vector2(640, FLOOR_Y - 80)]
	return t


static func _make_boss() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "boss"
	t.room_type = RoomTemplate.RoomType.BOSS
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.has_right_door = false
	t.boss_spawn_point = Vector2(640, FLOOR_Y - 60)
	return t

class_name TemplateLibrary
extends RefCounted
## 房间模板注册表 — M1 线性关卡与 M2 图生成共用

const ROOM_WIDTH := 1280.0
const ROOM_HEIGHT := 624.0
const ROOM_Y := 96.0
const FLOOR_Y := 688.0


static func build_floor_templates(_floor: int) -> Array[RoomTemplate]:
	return [
		_make_start(),
		_make_combat_a(),
		_make_combat_b(),
		_make_treasure_path(),
		_make_boss(),
	]


static func get_pool(room_type: RoomTemplate.RoomType, floor: int) -> Array[RoomTemplate]:
	var out: Array[RoomTemplate] = []
	for template in all_templates():
		if template.room_type == room_type and _weight(template, floor) > 0:
			out.append(template)
	return out


static func pick_template(room_type: RoomTemplate.RoomType, floor: int, rng: RandomNumberGenerator) -> RoomTemplate:
	var pool := get_pool(room_type, floor)
	if pool.is_empty():
		return null
	var total := 0
	for template in pool:
		total += _weight(template, floor)
	if total <= 0:
		return null
	var roll := rng.randi_range(0, total - 1)
	for template in pool:
		roll -= _weight(template, floor)
		if roll < 0:
			return template
	return pool[-1]


static func make_default(room_type: RoomTemplate.RoomType) -> RoomTemplate:
	match room_type:
		RoomTemplate.RoomType.START:
			return _make_start()
		RoomTemplate.RoomType.ELITE:
			return _make_elite_a()
		RoomTemplate.RoomType.TREASURE:
			return _make_treasure_a()
		RoomTemplate.RoomType.SHOP:
			return _make_shop_a()
		RoomTemplate.RoomType.REST:
			return _make_rest_a()
		RoomTemplate.RoomType.EVENT:
			return _make_event_a()
		RoomTemplate.RoomType.BOSS:
			return _make_boss()
		RoomTemplate.RoomType.PASSAGE:
			return _make_passage()
		_:
			return _make_combat_a()


static func all_templates() -> Array[RoomTemplate]:
	return [
		_make_start(),
		_make_combat_a(),
		_make_combat_b(),
		_make_combat_c(),
		_make_elite_a(),
		_make_treasure_a(),
		_make_shop_a(),
		_make_rest_a(),
		_make_event_a(),
		_make_boss(),
	]


static func _weight(template: RoomTemplate, floor: int) -> int:
	if template.weight_by_floor.is_empty():
		return 0
	return template.weight_by_floor[clampi(floor - 1, 0, template.weight_by_floor.size() - 1)]


static func _make_start() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "start"
	t.room_type = RoomTemplate.RoomType.START
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.has_left_door = false
	t.start_point = Vector2(160, FLOOR_Y - 40)
	t.weight_by_floor = [1, 1, 1]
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
	t.weight_by_floor = [3, 2, 1]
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
	t.weight_by_floor = [2, 3, 2]
	return t


static func _make_combat_c() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "combat_c"
	t.room_type = RoomTemplate.RoomType.COMBAT
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.platforms = [
		Rect2(380, 560, 200, 16),
		Rect2(840, 500, 160, 16),
		Rect2(620, 380, 220, 16),
	]
	t.enemy_spawn_points = [
		Vector2(500, FLOOR_Y - 40),
		Vector2(760, FLOOR_Y - 40),
		Vector2(1020, FLOOR_Y - 40),
	]
	t.weight_by_floor = [1, 3, 3]
	return t


static func _make_elite_a() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "elite_a"
	t.room_type = RoomTemplate.RoomType.ELITE
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.platforms = [
		Rect2(300, 520, 220, 16),
		Rect2(760, 430, 260, 16),
		Rect2(540, 300, 180, 16),
	]
	t.enemy_spawn_points = [
		Vector2(560, FLOOR_Y - 40),
		Vector2(900, FLOOR_Y - 40),
	]
	t.weight_by_floor = [0, 2, 3]
	return t


static func _make_treasure_a() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "treasure_a"
	t.room_type = RoomTemplate.RoomType.TREASURE
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.has_right_door = true
	t.item_spawn_points = [Vector2(640, FLOOR_Y - 80)]
	t.weight_by_floor = [2, 2, 2]
	return t


static func _make_treasure_path() -> RoomTemplate:
	var t := _make_treasure_a()
	t.template_name = "treasure_path"
	t.has_right_door = true
	return t


static func _make_shop_a() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "shop_a"
	t.room_type = RoomTemplate.RoomType.SHOP
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.has_right_door = true
	t.item_spawn_points = [Vector2(420, FLOOR_Y - 80), Vector2(860, FLOOR_Y - 80)]
	t.weight_by_floor = [1, 2, 2]
	return t


static func _make_rest_a() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "rest_a"
	t.room_type = RoomTemplate.RoomType.REST
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.has_right_door = true
	t.item_spawn_points = [Vector2(640, FLOOR_Y - 80)]
	t.weight_by_floor = [2, 1, 1]
	return t


static func _make_event_a() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "event_a"
	t.room_type = RoomTemplate.RoomType.EVENT
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.has_right_door = true
	t.item_spawn_points = [Vector2(640, FLOOR_Y - 80)]
	t.weight_by_floor = [1, 2, 3]
	return t


static func _make_boss() -> RoomTemplate:
	var t := RoomTemplate.new()
	t.template_name = "boss_tengu"
	t.room_type = RoomTemplate.RoomType.BOSS
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.has_right_door = false
	t.boss_spawn_point = Vector2(640, FLOOR_Y - 60)
	t.weight_by_floor = [1, 1, 1]
	return t


static func _make_passage() -> RoomTemplate:
	## 过道房：填补主路径空隙，无内容，两侧开门
	var t := RoomTemplate.new()
	t.template_name = "passage"
	t.room_type = RoomTemplate.RoomType.PASSAGE
	t.room_rect = Rect2(0, ROOM_Y, ROOM_WIDTH, ROOM_HEIGHT)
	t.weight_by_floor = [1, 1, 1]
	return t

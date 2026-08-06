class_name FloorGenConfig
extends RefCounted
## 楼层生成参数 — 边界值由 sanitize() 收紧

var min_main_rooms: int = 4
var max_main_rooms: int = 6
var branch_chance: float = 0.4
var side_room_types: Array = [
	RoomTemplate.RoomType.TREASURE,
	RoomTemplate.RoomType.SHOP,
	RoomTemplate.RoomType.REST,
	RoomTemplate.RoomType.EVENT,
]
var max_attempts: int = 8
var guarantee_rest: bool = true
var guarantee_treasure: bool = true
var guarantee_elite: bool = true


static func default_for_floor(floor: int) -> FloorGenConfig:
	var cfg := FloorGenConfig.new()
	match clampi(floor, 1, 3):
		1:
			cfg.min_main_rooms = 4
			cfg.max_main_rooms = 6
			cfg.branch_chance = 0.4
		2:
			cfg.min_main_rooms = 5
			cfg.max_main_rooms = 7
			cfg.branch_chance = 0.5
		3:
			cfg.min_main_rooms = 6
			cfg.max_main_rooms = 8
			cfg.branch_chance = 0.6
	return cfg


func sanitize() -> FloorGenConfig:
	min_main_rooms = maxi(min_main_rooms, 2)
	max_main_rooms = maxi(max_main_rooms, min_main_rooms)
	branch_chance = clampf(branch_chance, 0.0, 1.0)
	max_attempts = maxi(max_attempts, 0)
	if branch_chance <= 0.0 or side_room_types.is_empty():
		guarantee_rest = false
		guarantee_treasure = false
	return self

class_name ContentPlacer
extends RefCounted
## M1：按模板出生点放置敌人与 Boss（掉落/事件 M3 再做）

const ENEMY_SCENE := preload("res://scenes/enemies/templates/enemy_template.tscn")
const BOSS_SCENE := preload("res://scenes/enemies/boss_template.tscn")


func fill(graph: LevelGraph, floor: int) -> void:
	for room in graph.get_rooms():
		var base := room.instanced_node
		if base == null:
			continue
		match room.template.room_type:
			RoomTemplate.RoomType.COMBAT, RoomTemplate.RoomType.ELITE:
				_place_enemies(room, base, floor)
			RoomTemplate.RoomType.BOSS:
				_place_boss(room, base)


func _place_enemies(room: LevelGraph.RoomNode, base: Node2D, floor: int) -> void:
	for i in range(room.template.enemy_spawn_points.size()):
		var enemy := ENEMY_SCENE.instantiate()
		enemy.config = _pick_enemy_config(floor, i)
		base.add_child(enemy)
		enemy.global_position = base.global_position + room.template.enemy_spawn_points[i]


func _place_boss(room: LevelGraph.RoomNode, base: Node2D) -> void:
	var boss := BOSS_SCENE.instantiate()
	boss.config = load("res://data/enemies/tengu.tres")
	base.add_child(boss)
	boss.global_position = base.global_position + room.template.boss_spawn_point


func _pick_enemy_config(floor: int, index: int) -> EnemyConfig:
	var pool: Array[String] = []
	if floor <= 1:
		pool = ["soldier", "kodama"]
	elif floor == 2:
		pool = ["soldier", "lantern", "kasha"]
	else:
		pool = ["oni", "fumiko", "necromancer"]
	var cfg: Resource = load("res://data/enemies/%s.tres" % pool[index % pool.size()])
	return cfg as EnemyConfig

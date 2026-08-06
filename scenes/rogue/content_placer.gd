class_name ContentPlacer
extends RefCounted
## M3：内容填充 — 敌人/精英强化/Boss/宝箱/商店/休息/事件

const ENEMY_SCENE := preload("res://scenes/enemies/templates/enemy_template.tscn")
const BOSS_SCENE := preload("res://scenes/enemies/boss_template.tscn")

const ELITE_HP_MULTIPLIER := 2.5
const ELITE_ATK_MULTIPLIER := 1.5

var drop_currency_base: int = 7
var drop_currency_per_floor: int = 3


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
			RoomTemplate.RoomType.TREASURE:
				_place_treasure(room, base, floor)
			RoomTemplate.RoomType.SHOP:
				_place_shrines(room, base, Shrine.ShrineType.SHOP)
			RoomTemplate.RoomType.REST:
				_place_shrines(room, base, Shrine.ShrineType.REST)
			RoomTemplate.RoomType.EVENT:
				_place_shrines(room, base, Shrine.ShrineType.EVENT)


func _place_enemies(room: LevelGraph.RoomNode, base: Node2D, floor: int) -> void:
	var elite := room.template.room_type == RoomTemplate.RoomType.ELITE
	for i in range(room.template.enemy_spawn_points.size()):
		var enemy := ENEMY_SCENE.instantiate()
		var config := _pick_enemy_config(floor, i)
		if elite:
			config = _scale_elite_config(config)
		enemy.config = config
		base.add_child(enemy)
		_apply_enemy_sprite(enemy, config)
		enemy.global_position = base.global_position + room.template.enemy_spawn_points[i]


func _place_boss(room: LevelGraph.RoomNode, base: Node2D) -> void:
	var boss := BOSS_SCENE.instantiate()
	boss.config = load("res://data/enemies/tengu.tres")
	base.add_child(boss)
	_apply_enemy_sprite(boss, boss.config)
	boss.global_position = base.global_position + room.template.boss_spawn_point


func _apply_enemy_sprite(enemy: Node2D, config: EnemyConfig) -> void:
	if enemy == null or not enemy.has_node("Sprite2D"):
		return
	var sprite := enemy.get_node("Sprite2D") as Sprite2D
	if sprite == null or sprite.texture != null:
		return
	sprite.texture = PixelArt.creature_texture(_creature_color(config))
	sprite.scale = config.sprite_scale


func _creature_color(config: EnemyConfig) -> Color:
	if config != null and config.placeholder_color != Color(0.5, 0.5, 0.5):
		return config.placeholder_color
	var hue := float(abs(hash(config.enemy_id)) % 360) / 360.0
	return Color.from_hsv(hue, 0.55, 0.75)


func _place_treasure(room: LevelGraph.RoomNode, base: Node2D, floor: int) -> void:
	var points := room.template.item_spawn_points
	var buff_active := false
	if floor >= 2 and not points.is_empty():
		var roll := hash(room.grid_pos.x * 131 + room.grid_pos.y * 17 + floor * 31) % 100
		buff_active = roll < 35
	for i in range(points.size()):
		var point := points[i]
		var currency_pickup := ItemPickup.new()
		currency_pickup.pickup_type = "currency"
		currency_pickup.amount = drop_currency_base + floor * drop_currency_per_floor
		currency_pickup.position = point + Vector2(-40, 0)
		base.add_child(currency_pickup)
		if buff_active and i == 0:
			var buff := BuffShrine.new()
			buff.position = point + Vector2(40, 0)
			base.add_child(buff)
		else:
			var potion := ItemPickup.new()
			potion.pickup_type = "item"
			potion.item_id = "potion_hp"
			potion.amount = 1
			potion.position = point + Vector2(40, 0)
			base.add_child(potion)


func _place_shrines(room: LevelGraph.RoomNode, base: Node2D, shrine_type: int) -> void:
	for point in room.template.item_spawn_points:
		var shrine := Shrine.new()
		shrine.shrine_type = shrine_type
		shrine.position = point
		base.add_child(shrine)


func _scale_elite_config(config: EnemyConfig) -> EnemyConfig:
	var scaled := config.duplicate() as EnemyConfig
	scaled.max_hp = config.max_hp * ELITE_HP_MULTIPLIER
	scaled.attack = config.attack * ELITE_ATK_MULTIPLIER
	scaled.display_name = "精英·" + config.display_name
	return scaled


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

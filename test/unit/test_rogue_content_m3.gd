extends GutTest
## M3 测试：拾取物/商店/休息/事件/精英强化/掉落信号/保底规则


func before_each():
	RogueRun.start_run(12345)


func _placed_floor(seed_value: int, floor: int, cfg: FloorGenConfig = null) -> Dictionary:
	var graph := FloorGenerator.new().generate_floor(seed_value, floor, cfg)
	var root := Node2D.new()
	add_child_autofree(root)
	RoomPlacer.new().place(graph, root)
	ContentPlacer.new().fill(graph, floor)
	return {"graph": graph, "root": root}


func _count_type(graph: LevelGraph, room_type: RoomTemplate.RoomType) -> int:
	var n := 0
	for room in graph.get_rooms():
		if room.template.room_type == room_type:
			n += 1
	return n


func test_currency_pickup_adds_to_run():
	RogueRun.add_currency(10)
	var pickup := ItemPickup.new()
	pickup.pickup_type = "currency"
	pickup.amount = 7
	add_child_autofree(pickup)
	pickup.collect()
	assert_eq(RogueRun.currency, 17, "货币拾取应累加")


func test_item_pickup_adds_to_inventory():
	var before := InventoryManager.get_item_count("potion_hp")
	var pickup := ItemPickup.new()
	pickup.pickup_type = "item"
	pickup.item_id = "potion_hp"
	pickup.amount = 1
	add_child_autofree(pickup)
	pickup.collect()
	assert_eq(InventoryManager.get_item_count("potion_hp"), before + 1, "物品拾取应进背包")


func test_shop_shrine_spends_currency_and_gives_potion():
	RogueRun.add_currency(100)
	var shrine := Shrine.new()
	shrine.shrine_type = Shrine.ShrineType.SHOP
	shrine.cost = 30
	add_child_autofree(shrine)
	var before := InventoryManager.get_item_count("potion_hp")
	var ok := shrine.trigger()
	assert_true(ok, "货币足够时应购买成功")
	assert_eq(RogueRun.currency, 70, "商店应扣除货币")
	assert_eq(InventoryManager.get_item_count("potion_hp"), before + 1, "商店应发放 HP 药水")
	assert_false(shrine.is_available(), "商店应只能使用一次")


func test_shop_shrine_rejects_when_currency_insufficient():
	var shrine := Shrine.new()
	shrine.shrine_type = Shrine.ShrineType.SHOP
	shrine.cost = 30
	add_child_autofree(shrine)
	var before := InventoryManager.get_item_count("potion_hp")
	var ok := shrine.trigger()
	assert_false(ok, "货币不足时应拒绝购买")
	assert_eq(RogueRun.currency, 0, "货币不足不应扣款")
	assert_eq(InventoryManager.get_item_count("potion_hp"), before, "货币不足不应发放物品")
	assert_true(shrine.is_available(), "购买失败后商店应仍可用")


func test_rest_shrine_heals_player():
	DataManager.set_attr("hp", 40.0)
	var shrine := Shrine.new()
	shrine.shrine_type = Shrine.ShrineType.REST
	shrine.heal_amount = 30.0
	add_child_autofree(shrine)
	assert_true(shrine.trigger(), "休息点应可使用")
	assert_almost_eq(DataManager.get_attr("hp"), 70.0, 0.01, "休息应恢复 30 HP")


func test_event_shrine_success_outcome_gives_currency():
	var shrine := Shrine.new()
	shrine.shrine_type = Shrine.ShrineType.EVENT
	shrine.currency_reward = 40
	add_child_autofree(shrine)
	assert_true(shrine.trigger(0), "事件成功分支应生效")
	assert_eq(RogueRun.currency, 40, "成功分支应获得货币")


func test_event_shrine_risk_outcome_costs_hp():
	DataManager.set_attr("hp", 100.0)
	var shrine := Shrine.new()
	shrine.shrine_type = Shrine.ShrineType.EVENT
	shrine.risk_hp_cost = 15.0
	add_child_autofree(shrine)
	assert_true(shrine.trigger(1), "事件风险分支应生效")
	assert_almost_eq(DataManager.get_attr("hp"), 85.0, 0.01, "风险分支应扣 15 HP")


func test_treasure_room_spawns_pickups():
	var data := _placed_floor(1, 1)
	var treasure_count := 0
	var currency_pickups := 0
	var item_pickups := 0
	for room in data.graph.get_rooms():
		if room.template.room_type == RoomTemplate.RoomType.TREASURE:
			treasure_count += 1
			for child in room.instanced_node.get_children():
				if child is ItemPickup:
					if child.pickup_type == "currency":
						currency_pickups += 1
					else:
						item_pickups += 1
	assert_gt(treasure_count, 0, "默认生成应保证宝箱房")
	assert_gt(currency_pickups, 0, "宝箱房应有货币拾取")
	assert_gt(item_pickups, 0, "宝箱房应有物品拾取")


func test_special_rooms_spawn_shrines():
	for room_type in [
		RoomTemplate.RoomType.SHOP,
		RoomTemplate.RoomType.REST,
		RoomTemplate.RoomType.EVENT,
	]:
		var graph := LevelGraph.new()
		var start := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.START), Vector2i.ZERO)
		var special := graph.add_room(TemplateLibrary.make_default(room_type), Vector2i(2, 0))
		var boss := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.BOSS), Vector2i(4, 0))
		graph.connect_rooms(start, special)
		graph.connect_rooms(special, boss)
		var root := Node2D.new()
		add_child_autofree(root)
		RoomPlacer.new().place(graph, root)
		ContentPlacer.new().fill(graph, 1)
		var shrine_count := 0
		for child in special.instanced_node.get_children():
			if child is Shrine:
				shrine_count += 1
		assert_gt(shrine_count, 0, "%s 房应生成交互点" % room_type)


func test_elite_enemies_are_scaled():
	var graph := LevelGraph.new()
	var start := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.START), Vector2i.ZERO)
	var elite := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.ELITE), Vector2i(2, 0))
	var boss := graph.add_room(TemplateLibrary.make_default(RoomTemplate.RoomType.BOSS), Vector2i(4, 0))
	graph.connect_rooms(start, elite)
	graph.connect_rooms(elite, boss)
	var root := Node2D.new()
	add_child_autofree(root)
	RoomPlacer.new().place(graph, root)
	ContentPlacer.new().fill(graph, 3)
	await get_tree().physics_frame
	for child in elite.instanced_node.get_children():
		if child is EnemyBase and not child is BossBase:
			var base_cfg: EnemyConfig = load("res://data/enemies/%s.tres" % child.config.enemy_id)
			assert_almost_eq(child.config.max_hp, base_cfg.max_hp * 2.5, 0.01, "精英 HP 应放大 2.5 倍")
			assert_almost_eq(child.config.attack, base_cfg.attack * 1.5, 0.01, "精英 ATK 应放大 1.5 倍")
			assert_true(child.config.display_name.begins_with("精英"), "精英应有名称前缀")


func test_elite_config_is_duplicated_not_mutated():
	var base: EnemyConfig = load("res://data/enemies/oni.tres")
	var placer := ContentPlacer.new()
	var scaled := placer._scale_elite_config(base)
	assert_almost_eq(base.max_hp, load("res://data/enemies/oni.tres").max_hp, 0.01, "原配置不应被修改")
	assert_gt(scaled.max_hp, base.max_hp, "副本应被放大")
	assert_not_same(scaled, base, "精英应使用配置副本")


func test_default_floor_guarantees_rest_and_treasure():
	for seed in range(20):
		var graph := FloorGenerator.new().generate_floor(seed, 1)
		assert_gt(_count_type(graph, RoomTemplate.RoomType.REST), 0, "seed=%d 应保底休息房" % seed)
		assert_gt(_count_type(graph, RoomTemplate.RoomType.TREASURE), 0, "seed=%d 应保底宝箱房" % seed)


func test_floor_two_plus_guarantees_elite():
	for seed in range(20):
		var graph := FloorGenerator.new().generate_floor(seed, 2)
		assert_gt(_count_type(graph, RoomTemplate.RoomType.ELITE), 0, "seed=%d 楼层2应保底精英房" % seed)


func test_guarantees_disabled_when_branch_chance_zero():
	var cfg := FloorGenConfig.default_for_floor(1)
	cfg.branch_chance = 0.0
	var graph := FloorGenerator.new().generate_floor(1, 1, cfg)
	assert_eq(_count_type(graph, RoomTemplate.RoomType.REST), 0, "branch_chance=0 不应有休息房")
	assert_eq(_count_type(graph, RoomTemplate.RoomType.TREASURE), 0, "branch_chance=0 不应有宝箱房")


func test_event_bus_enemy_died_signal_emits():
	var received := []
	EventBus.enemy_died.connect(func(_id: int, _pos: Vector2) -> void: received.append([_id, _pos]), CONNECT_ONE_SHOT)
	EventBus.enemy_died.emit(7, Vector2(3, 4))
	assert_eq(received.size(), 1, "信号应触发一次")
	assert_eq(received[0][0], 7)
	assert_eq(received[0][1], Vector2(3, 4))

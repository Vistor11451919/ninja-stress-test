extends GutTest
## M4 测试：局末闭环 — 楼层推进 / Boss 信号 / 传送门 / 结算 UI / 死亡 / 重开


func before_each():
	RogueRun.start_run(100)
	DataManager.set_attr("hp", DataManager.get_attr("max_hp", 100.0))


func test_run_manager_floor_progression():
	RogueRun.start_run(1)
	assert_eq(RogueRun.current_floor, 1)
	assert_false(RogueRun.is_finished)
	assert_false(RogueRun.is_last_floor())
	RogueRun.next_floor()
	RogueRun.next_floor()
	assert_eq(RogueRun.current_floor, 3)
	assert_true(RogueRun.is_last_floor(), "第 3 层应是最后一层")


func test_run_manager_finish_and_restart():
	RogueRun.start_run(1)
	RogueRun.finish_run(true)
	assert_true(RogueRun.is_finished)
	assert_true(RogueRun.won)
	RogueRun.start_run(2)
	assert_false(RogueRun.is_finished)
	assert_eq(RogueRun.currency, 0, "重开应清空货币")


func test_run_manager_finish_is_idempotent():
	RogueRun.finish_run(true)
	RogueRun.finish_run(false)
	assert_true(RogueRun.won, "重复结束不应覆盖结果")


func test_floor_portal_emits_once_on_player():
	var portal := FloorPortal.new()
	add_child_autofree(portal)
	var fake_player := Node2D.new()
	fake_player.add_to_group("player")
	add_child_autofree(fake_player)
	var hits := []
	portal.portal_entered.connect(func(_body: Node2D) -> void: hits.append(1))
	portal._on_body_entered(fake_player)
	portal._on_body_entered(fake_player)
	assert_eq(hits.size(), 1, "传送门应只触发一次")


func test_run_ui_game_over_and_victory():
	var ui := RunUI.new()
	add_child_autofree(ui)
	ui.show_game_over(2)
	assert_true(ui.is_showing())
	assert_eq(ui.title_label.text, "你死了")
	ui.hide_panel()
	assert_false(ui.is_showing())
	ui.show_victory(3)
	assert_true(ui.is_showing())
	assert_eq(ui.title_label.text, "胜利！")


func test_boss_die_cleanup_emits_boss_defeated():
	var received := []
	EventBus.boss_defeated.connect(func(_id: int) -> void: received.append(_id), CONNECT_ONE_SHOT)
	var boss := preload("res://scenes/enemies/boss_template.tscn").instantiate()
	boss.config = load("res://data/enemies/tengu.tres")
	add_child_autofree(boss)
	await get_tree().physics_frame
	boss._die_cleanup()
	await get_tree().process_frame
	assert_eq(received.size(), 1, "Boss 死亡应发 boss_defeated 信号")


func test_boss_defeat_spawns_portal_in_boss_room():
	var level := preload("res://scenes/rogue/rogue_test_level.tscn").instantiate()
	add_child_autofree(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	EventBus.boss_defeated.emit(1)
	await get_tree().physics_frame
	var portals := get_tree().get_nodes_in_group("floor_portals")
	assert_eq(portals.size(), 1, "Boss 击败后应生成传送门")
	assert_not_null(level._boss_portal, "关卡应持有传送门引用")


func test_death_ends_run_with_game_over_ui():
	var level := preload("res://scenes/rogue/rogue_test_level.tscn").instantiate()
	add_child_autofree(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	DataManager.set_attr("hp", 0.0)
	level._check_player_death()
	assert_true(RogueRun.is_finished, "HP=0 应结束本局")
	assert_true(level.run_ui.is_showing(), "死亡应显示结算界面")
	assert_eq(level.run_ui.title_label.text, "你死了")


func test_portal_advances_floor():
	var level := preload("res://scenes/rogue/rogue_test_level.tscn").instantiate()
	add_child_autofree(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var start_floor := RogueRun.current_floor
	level._on_portal_entered(null)
	await get_tree().physics_frame
	assert_eq(RogueRun.current_floor, start_floor + 1, "传送门应推进一层")
	assert_false(RogueRun.is_finished)


func test_portal_on_last_floor_wins():
	var level := preload("res://scenes/rogue/rogue_test_level.tscn").instantiate()
	add_child_autofree(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	RogueRun.current_floor = RogueRun.max_floors
	level._on_portal_entered(null)
	assert_true(RogueRun.is_finished, "最后一层进传送门应结束本局")
	assert_true(RogueRun.won, "最后一层进传送门应为胜利")
	assert_true(level.run_ui.is_showing())
	assert_eq(level.run_ui.title_label.text, "胜利！")


func test_restart_key_starts_new_run():
	var level := preload("res://scenes/rogue/rogue_test_level.tscn").instantiate()
	add_child_autofree(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	RogueRun.finish_run(false)
	var ev := InputEventKey.new()
	ev.keycode = KEY_R
	ev.pressed = true
	level._unhandled_input(ev)
	assert_false(RogueRun.is_finished, "R 应重开新一局")
	assert_eq(RogueRun.current_floor, 1)


func test_building_floor_one_resets_player_hp():
	var level := preload("res://scenes/rogue/rogue_test_level.tscn").instantiate()
	add_child_autofree(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	DataManager.set_attr("hp", 0.0)
	level._build_floor(1)
	await get_tree().physics_frame
	assert_gt(DataManager.get_attr("hp"), 0.0, "重建第 1 层应恢复 HP（修复重开秒死）")

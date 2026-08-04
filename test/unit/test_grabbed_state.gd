extends GutTest

## GrabbedState 单元测试 — 进入/退出锁定与解锁

const PLAYER_SCENE = preload("res://scenes/player/player.tscn")

func _make_player():
	var p = PLAYER_SCENE.instantiate()
	add_child_autofree(p)
	await get_tree().physics_frame
	return p

func test_grabbed_locks_and_exit_unlocks():
	var p = await _make_player()
	var state = p._sm.get_state("Grabbed")
	state.enter("Idle", {"grappler_id": 2})
	assert_true(WorldManager.is_entity_locked(p.entity_id), "被投技时玩家应锁定")
	assert_true(WorldManager.is_entity_locked(2), "投技者应锁定")
	state.exit()
	assert_false(WorldManager.is_entity_locked(p.entity_id), "挣脱后玩家应解锁")
	assert_false(WorldManager.is_entity_locked(2), "挣脱后投技者应解锁")

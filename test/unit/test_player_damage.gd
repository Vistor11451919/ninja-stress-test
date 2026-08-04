extends GutTest

## 玩家 HP 结算回归测试 — P0：take_damage 必须扣血并可达 Die

const PLAYER_SCENE = preload("res://scenes/player/player.tscn")

func _frames(n: int = 1):
	for _i in range(n):
		await get_tree().physics_frame

func _make_player():
	var p = PLAYER_SCENE.instantiate()
	add_child_autofree(p)
	await _frames()
	return p

func test_take_damage_reduces_hp():
	DataManager.set_attr("hp", 100.0)
	var p = await _make_player()
	p.take_damage(10.0, 2, {})
	assert_eq(DataManager.get_attr("hp", 0.0), 90.0, "受击后 HP 应减少 10")

func test_take_damage_does_not_go_below_zero():
	DataManager.set_attr("hp", 5.0)
	var p = await _make_player()
	p.take_damage(999.0, 2, {})
	assert_eq(DataManager.get_attr("hp", 0.0), 0.0, "HP 不应低于 0")
	assert_eq(p._sm.get_current_state_name(), "Die", "HP 归零应进入 Die")

func test_take_damage_when_already_dead_stays_die():
	DataManager.set_attr("hp", 0.0)
	var p = await _make_player()
	p.take_damage(5.0, 2, {})
	assert_eq(p._sm.get_current_state_name(), "Die", "死亡后受击应保持 Die")

func test_fatal_damage_records_death():
	DataManager.set_attr("hp", 10.0)
	GameManager.record_death_call_count = 0
	var p = await _make_player()
	p.take_damage(999.0, 2, {})
	assert_eq(GameManager.record_death_call_count, 1, "死亡应记录一次")

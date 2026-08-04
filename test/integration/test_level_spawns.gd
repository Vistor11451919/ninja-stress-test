extends GutTest

## 集成测试 — P0：测试关卡所有敌人应出生在地面以上，不会开局掉出世界

const TEST_LEVEL = preload("res://scenes/test/test_level.tscn")
const GROUND_TOP_Y := 624.0

func _frames(n: int = 1):
	for _i in range(n):
		await get_tree().physics_frame

func _collect_enemies(level: Node) -> Array:
	var enemies: Array = []
	for child in level.get_children():
		if child is EnemyBase:
			enemies.append(child)
	return enemies

func test_all_enemies_spawn_above_ground():
	var level = TEST_LEVEL.instantiate()
	add_child_autofree(level)
	await _frames(2)
	var enemies = _collect_enemies(level)
	assert_gt(enemies.size(), 5, "测试关卡应包含敌人")
	for e in enemies:
		assert_lt(e.global_position.y, GROUND_TOP_Y, "%s 出生点应在地面以上" % e.name)

func test_enemies_do_not_fall_out_of_world():
	var level = TEST_LEVEL.instantiate()
	add_child_autofree(level)
	await _frames(40)
	for e in _collect_enemies(level):
		if is_instance_valid(e):
			assert_lt(e.global_position.y, GROUND_TOP_Y + 100.0, "%s 不应掉出世界" % e.name)
			assert_gt(e.hp, 0.0, "%s 不应开局死亡" % e.name)

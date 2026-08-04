extends GutTest

## DataManager 实体归属回归测试 — P0：heal 必须作用于 caster 而非玩家

const ENEMY_SCENE = preload("res://scenes/enemies/templates/enemy_template.tscn")
const SOLDIER_CFG = preload("res://data/enemies/soldier.tres")

func _make_enemy():
	var e = ENEMY_SCENE.instantiate()
	e.config = SOLDIER_CFG
	add_child_autofree(e)
	await get_tree().physics_frame
	return e

func test_modify_attribute_heals_enemy_not_player():
	DataManager.set_attr("hp", 50.0)
	var e = await _make_enemy()
	var before = e.hp
	DataManager.modify_attribute(e.entity_id, "hp", 20.0)
	assert_eq(e.hp, min(before + 20.0, e.max_hp), "敌人 HP 应被治疗")
	assert_eq(DataManager.get_attr("hp", 0.0), 50.0, "玩家 HP 不应变化")

func test_atomic_heal_targets_enemy():
	AtomicEffectRegistry.register_defaults()
	DataManager.set_attr("hp", 50.0)
	var e = await _make_enemy()
	var before = e.hp
	AtomicEffectRegistry.execute("heal", {"caster_id": e.entity_id}, {"amount": 10.0})
	assert_eq(e.hp, min(before + 10.0, e.max_hp), "heal 效果应治疗敌人")
	assert_eq(DataManager.get_attr("hp", 0.0), 50.0, "玩家 HP 不应被敌人 heal 影响")

func test_modify_attribute_unknown_entity_is_noop():
	DataManager.set_attr("hp", 50.0)
	DataManager.modify_attribute(99999, "hp", 20.0)
	assert_eq(DataManager.get_attr("hp", 0.0), 50.0, "未知实体不应影响玩家")

extends GutTest

## Boss 阶段管理单元测试
## 覆盖: 阶段初始化 / 血量阈值转换 / 阶段配置应用 / 弱点元素 / 防重复 / 边界条件

const BOSS_SCENE = preload("res://scenes/enemies/boss_template.tscn")
const SOLDIER_CFG = preload("res://data/enemies/soldier.tres")

# 注意: EnemyBase._ready() 从 config 覆盖 max_hp
# SOLDIER_CFG.max_hp = 60, 所有阈值计算基于 max_hp=60
const BOSS_MAX_HP = 60.0

func _frames(n: int = 1):
	for _i in range(n):
		await get_tree().physics_frame

func _make_phase(name: String, threshold: float, weakness: String = "",
	patterns: Array[String] = [], speed_mult: float = 1.0, atk_rate_mult: float = 1.0) -> BossPhaseConfig:

	var cfg = BossPhaseConfig.new()
	cfg.phase_name = name
	cfg.health_threshold = threshold
	cfg.weakness_element = weakness
	cfg.new_attack_patterns = patterns.duplicate()
	cfg.move_speed_multiplier = speed_mult
	cfg.attack_rate_multiplier = atk_rate_mult
	return cfg

func _make_boss(phases: Array[BossPhaseConfig]):
	var boss = BOSS_SCENE.instantiate()
	boss.config = SOLDIER_CFG
	boss.phase_manager = boss.get_node("AI/PhaseManager")
	boss.phase_manager.phases = phases
	# 添加 HPLabel — boss 模板缺少该节点而 EnemyBase._ready() 需要它
	var hp_label = Label.new()
	hp_label.name = "HPLabel"
	boss.get_node("Visuals").add_child(hp_label)
	add_child_autofree(boss)
	await _frames()
	return { boss = boss, pm = boss.phase_manager }

# =============================================================================
# 1. 阶段初始化
# =============================================================================

func test_phase_manager_initializes_first_phase():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("Phase1", 1.0),
		_make_phase("Phase2", 0.5),
	]
	var ctx = await _make_boss(phases)
	assert_eq(ctx.pm.current_phase, 0, "初始化后应在 Phase 0")

func test_phase_enters_zero_on_init():
	var phases: Array[BossPhaseConfig] = [_make_phase("First", 1.0)]
	var ctx = await _make_boss(phases)
	assert_eq(ctx.pm.current_phase, 0)
	assert_eq(ctx.boss.get_blackboard("boss_current_phase"), 0, "黑板值应为 0")

func test_phase_init_with_single_phase():
	var phases: Array[BossPhaseConfig] = [_make_phase("Only", 1.0)]
	var ctx = await _make_boss(phases)
	assert_eq(ctx.pm.current_phase, 0, "单个阶段也能初始化")

func test_phase_init_applies_attack_patterns():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0, "", ["slash", "thrust"]),
	]
	var ctx = await _make_boss(phases)
	assert_eq(ctx.boss._current_attack_patterns, ["slash", "thrust"], "初始化应设置攻击模式")

# =============================================================================
# 2. 血量阈值转换
# =============================================================================

func test_phase_transitions_on_health_threshold():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0),
		_make_phase("P2", 0.5),
	]
	var ctx = await _make_boss(phases)
	# HP=20, ratio=20/60=0.333 ≤ 0.5 → P2
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, BOSS_MAX_HP, 20.0)
	await _frames()
	assert_eq(ctx.pm.current_phase, 1, "HP ≤ 50% 后应切换到 Phase 1")

func test_phase_transition_on_exact_threshold():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0),
		_make_phase("P2", 0.5),
	]
	var ctx = await _make_boss(phases)
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, BOSS_MAX_HP, 30.0)
	await _frames()
	assert_eq(ctx.pm.current_phase, 1, "HP 刚好 50% 应触发转换")

func test_no_transition_above_threshold():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0),
		_make_phase("P2", 0.3),
	]
	var ctx = await _make_boss(phases)
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, BOSS_MAX_HP, 30.0)
	await _frames()
	assert_eq(ctx.pm.current_phase, 0, "HP 未低于阈值不应切换")

func test_multiple_phase_progression():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0),
		_make_phase("P2", 0.6),
		_make_phase("P3", 0.3),
	]
	var ctx = await _make_boss(phases)
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, BOSS_MAX_HP, 30.0)
	await _frames()
	assert_eq(ctx.pm.current_phase, 1, "HP 50% → P2")
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, 30.0, 10.0)
	await _frames()
	assert_eq(ctx.pm.current_phase, 2, "HP 16% → P3")

func test_skipped_threshold_queue():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0),
		_make_phase("P2", 0.6),
		_make_phase("P3", 0.3),
	]
	var ctx = await _make_boss(phases)
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, BOSS_MAX_HP, 5.0)
	await _frames()
	assert_eq(ctx.pm.current_phase, 1, "第一帧应进 P2")
	# 再次 emit 触发 P3 检查
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, 30.0, 5.0)
	await _frames()
	assert_eq(ctx.pm.current_phase, 2, "再次 emit 后应进 P3")

# =============================================================================
# 3. 阶段配置应用
# =============================================================================

func test_phase_speed_multiplier_applied():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0),
		_make_phase("P2", 0.5, "", [], 2.0),
	]
	var ctx = await _make_boss(phases)
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, BOSS_MAX_HP, 20.0)
	await _frames()
	assert_eq(ctx.boss._speed_multiplier, 2.0, "P2 应设置 2x 移速")

func test_phase_attack_rate_multiplier_applied():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0),
		_make_phase("P2", 0.5, "", [], 1.0, 1.5),
	]
	var ctx = await _make_boss(phases)
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, BOSS_MAX_HP, 20.0)
	await _frames()
	assert_eq(ctx.boss._attack_rate_multiplier, 1.5, "P2 应设置 1.5x 攻速")

func test_phase_new_attack_patterns_applied():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0),
		_make_phase("P2", 0.5, "", ["enrage"]),
	]
	var ctx = await _make_boss(phases)
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, BOSS_MAX_HP, 20.0)
	await _frames()
	assert_eq(ctx.boss._current_attack_patterns, ["enrage"], "P2 应更新攻击模式")

# =============================================================================
# 4. 弱点元素
# =============================================================================

func test_weakness_element_stored_in_blackboard():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0, "fire"),
	]
	var ctx = await _make_boss(phases)
	assert_eq(ctx.boss.get_blackboard("boss_weakness"), "fire", "弱点元素应写入黑板")

func test_weakness_element_bonus_damage():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0, "fire"),
	]
	var ctx = await _make_boss(phases)
	var caster_id = ctx.boss.entity_id

	ctx.boss.take_damage(10, caster_id, {"element": "ice"})
	await _frames(25)
	var hp_ice = ctx.boss.hp
	var ice_damage = BOSS_MAX_HP - hp_ice

	ctx.boss.take_damage(10, caster_id, {"element": "fire"})
	await _frames()
	var hp_fire = ctx.boss.hp
	var fire_damage = hp_ice - hp_fire

	assert_gt(fire_damage, ice_damage, "弱点元素 fire 伤害应高于非弱点 ice")

func test_weakness_no_bonus_when_phase_has_no_weakness():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0),
	]
	var ctx = await _make_boss(phases)
	var caster_id = ctx.boss.entity_id

	ctx.boss.take_damage(10, caster_id, {"element": "fire"})
	await _frames()
	assert_eq(ctx.boss.hp, 50.0, "无弱点阶段不应有元素加成")

# =============================================================================
# 5. 防重复与边界
# =============================================================================

func test_same_phase_no_reentry():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0),
		_make_phase("P2", 0.5),
	]
	var ctx = await _make_boss(phases)
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, BOSS_MAX_HP, 20.0)
	await _frames()
	assert_eq(ctx.pm.current_phase, 1)
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, 20.0, 10.0)
	await _frames()
	assert_eq(ctx.pm.current_phase, 1, "不应重复进入已激活的阶段")

func test_phase_out_of_bounds_safe():
	var phases: Array[BossPhaseConfig] = [_make_phase("P1", 1.0)]
	var ctx = await _make_boss(phases)
	ctx.pm.enter_phase(5)
	assert_eq(ctx.pm.current_phase, 0, "超出索引不应执行")

func test_phase_manager_emits_signal():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0),
		_make_phase("P2", 0.5),
	]
	var ctx = await _make_boss(phases)
	watch_signals(ctx.pm)
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, BOSS_MAX_HP, 20.0)
	await _frames()
	assert_signal_emitted(ctx.pm, "phase_changed", "阶段转换应发射 phase_changed 信号")

func test_get_current_config():
	var phases: Array[BossPhaseConfig] = [
		_make_phase("P1", 1.0),
		_make_phase("P2", 0.5),
	]
	var ctx = await _make_boss(phases)
	var cfg = ctx.pm.get_current_config()
	assert_not_null(cfg)
	if cfg:
		assert_eq(cfg.phase_name, "P1")
	EventBus.entity_health_changed.emit(ctx.boss.entity_id, BOSS_MAX_HP, 20.0)
	await _frames()
	cfg = ctx.pm.get_current_config()
	if cfg:
		assert_eq(cfg.phase_name, "P2")

func test_no_phases_does_not_crash():
	var boss = BOSS_SCENE.instantiate()
	boss.config = SOLDIER_CFG
	var pm: BossPhaseManager = boss.get_node("AI/PhaseManager")
	pm.phases.clear()
	boss.phase_manager = pm
	var hp_label = Label.new()
	hp_label.name = "HPLabel"
	boss.get_node("Visuals").add_child(hp_label)
	add_child_autofree(boss)
	await _frames()
	assert_eq(pm.current_phase, -1, "无阶段时 current_phase 应为 -1")

func test_boss_without_phases_still_works():
	var boss = BOSS_SCENE.instantiate()
	boss.config = SOLDIER_CFG
	var pm: BossPhaseManager = boss.get_node("AI/PhaseManager")
	boss.phase_manager = pm
	var hp_label = Label.new()
	hp_label.name = "HPLabel"
	boss.get_node("Visuals").add_child(hp_label)
	add_child_autofree(boss)
	await _frames()
	assert_eq(pm.phases.size(), 0, "默认 phases 应为空")
	assert_eq(pm.current_phase, -1, "无 phases 时 current_phase 应为 -1")

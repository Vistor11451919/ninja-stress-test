extends Node2D

## 敌人 AI 测试关卡 — 10 种敌人 + Tengu Boss

const BOSS_MON = preload("res://scenes/test/boss_monitor.gd")
const ART_SEL = preload("res://scenes/test/ninja_art_selector.gd")

func _ready():
	AbilityRegistry.unlock_all()
	DataManager.set_attr("chakra", DataManager.get_attr("max_chakra", 50.0))

	# 装备所有 12 种忍术
	var arts = [
		"shuriken", "heal", "flare", "ice_shard", "wind_slash",
		"razor_ring", "teleport", "explosion", "healing_aura",
		"summon_decoy", "ice_wall", "thunder", "smoke",
	]
	for i in range(arts.size()):
		if i >= 10:  # 最多 10 个槽位
			break
		var a = load("res://data/ninja_arts/%s.tres" % arts[i])
		if a:
			DataManager.equip_ninja_art(a, i)

	# 添加忍术选择器 UI
	var selector = ART_SEL.new()
	add_child(selector)

	await get_tree().process_frame

	# 为 Boss 敌人添加忍者艺术关联（通过测试脚本手动附加）
	for child in get_children():
		if child is BossBase:
			_setup_tengu(child)
			break

func _setup_tengu(boss: BossBase):
	# 确保 phase_manager 引用
	var pm: BossPhaseManager = boss.phase_manager
	if not pm:
		pm = boss.get_node("AI/PhaseManager") as BossPhaseManager
		boss.phase_manager = pm
	# 加载阶段配置
	pm.phases = [
		load("res://data/enemies/boss_phase_calm.tres"),
		load("res://data/enemies/boss_phase_angry.tres"),
		load("res://data/enemies/boss_phase_frenzy.tres"),
	]
	pm.initialize(boss)

	# 为 Boss 附加忍术（Tengu 各阶段使用不同忍术）
	var wind = load("res://data/ninja_arts/wind_slash.tres")
	var thunder = load("res://data/ninja_arts/thunder.tres")
	var ring = load("res://data/ninja_arts/razor_ring.tres")

	# 阶段 0 (Calm): 使用风切
	if pm.current_phase == 0:
		boss._current_ninja_arts = [wind]
	# 阶段 1 (Angry): 追加雷击
	var angry_cfg = pm.get_current_config() if pm.current_phase == 1 else null
	if angry_cfg:
		boss._current_ninja_arts = [wind, thunder]
	# 阶段 2 (Frenzy): 追加全屏弹幕
	var frenzy_cfg = pm.get_current_config() if pm.current_phase == 2 else null
	if frenzy_cfg:
		boss._current_ninja_arts = [wind, thunder, ring]

	var mon = BOSS_MON.new()
	add_child(mon)
	mon.watch(boss)
	print("  [Tengu监视器] 就绪")

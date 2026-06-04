extends Node2D

## 敌人 AI 测试关卡 — 10 种敌人 + Tengu Boss

const LANTERN_MON = preload("res://scenes/test/lantern_monitor.gd")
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
		if i >= 10:
			break
		var a = load("res://data/ninja_arts/%s.tres" % arts[i])
		if a:
			DataManager.equip_ninja_art(a, i)

	var selector = ART_SEL.new()
	add_child(selector)

	await get_tree().process_frame

	# 提灯怪监视器
	for child in get_children():
		if child is EnemyBase and child.config and child.config.enemy_id == "lantern":
			var mon = LANTERN_MON.new()
			add_child(mon)
			mon.watch(child)
			print("  [Lantern监视器] 就绪")
			break

	# Tengu Boss 阶段配置
	for child in get_children():
		if child is BossBase:
			_setup_tengu(child)
			break

func _setup_tengu(boss: BossBase):
	var pm: BossPhaseManager = boss.phase_manager
	if not pm:
		pm = boss.get_node("AI/PhaseManager") as BossPhaseManager
		boss.phase_manager = pm
	pm.phases = [
		load("res://data/enemies/boss_phase_calm.tres"),
		load("res://data/enemies/boss_phase_angry.tres"),
		load("res://data/enemies/boss_phase_frenzy.tres"),
	]
	pm.initialize(boss)

	var wind = load("res://data/ninja_arts/wind_slash.tres")
	var thunder = load("res://data/ninja_arts/thunder.tres")
	var ring = load("res://data/ninja_arts/razor_ring.tres")

	if pm.current_phase == 0:
		boss._current_ninja_arts = [wind]
	var angry_cfg = pm.get_current_config() if pm.current_phase == 1 else null
	if angry_cfg:
		boss._current_ninja_arts = [wind, thunder]
	var frenzy_cfg = pm.get_current_config() if pm.current_phase == 2 else null
	if frenzy_cfg:
		boss._current_ninja_arts = [wind, thunder, ring]

	print("  [Tengu] 阶段配置就绪")

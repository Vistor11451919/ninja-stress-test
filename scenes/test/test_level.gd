extends Node2D

## 敌人 AI 测试关卡 — 10 种敌人 + Tengu Boss

const ONI_MON = preload("res://scenes/test/oni_monitor.gd")
const ART_SEL = preload("res://scenes/test/ninja_art_selector.gd")

func _ready():
	_setup_navigation()
	AbilityRegistry.unlock_all()
	DataManager.set_attr("chakra", DataManager.get_attr("max_chakra", 50.0))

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
	add_child(preload("res://scenes/ui/inventory_ui.tscn").instantiate())

	await get_tree().process_frame

	for child in get_children():
		if child is EnemyBase and child.config and child.config.enemy_id == "oni":
			var mon = ONI_MON.new()
			add_child(mon)
			mon.watch(child)
			print("  [Oni监视器] 就绪")
			break

	for child in get_children():
		if child is BossBase:
			_setup_tengu(child)
			break


func _setup_navigation():
	## 创建 NavigationRegion2D，覆盖全关卡
	var region = NavigationRegion2D.new()
	region.name = "NavigationRegion"

	var poly = NavigationPolygon.new()
	var source_geometry = NavigationMeshSourceGeometryData2D.new()
	var margin = 64.0
	var level_w = 6400.0
	var level_top = 100.0
	var level_bottom = 720.0

	# 外边框：从 level_top 到 Ground 下方
	var bounds = PackedVector2Array([
		Vector2(-margin, level_top),
		Vector2(level_w + margin, level_top),
		Vector2(level_w + margin, level_bottom),
		Vector2(-margin, level_bottom),
	])
	source_geometry.add_traversable_outline(bounds)

	# 障碍物轮廓（平台 + 地面）— 顺时针 = 掏洞
	var obstacles = [
		# Ground: 中心 (600,640) 尺寸 6400x32 → 左上(-2600, 624) 右下(3800, 656)
		Rect2(600 - 3200, 640 - 16, 6400, 32),
		# Platform1: 中心 (300,480) 尺寸 200x16
		Rect2(300 - 100, 480 - 8, 200, 16),
		# Platform2: 中心 (1000,400) 尺寸 300x16
		Rect2(1000 - 150, 400 - 8, 300, 16),
		# Platform3: 中心 (2000,460) 尺寸 300x16
		Rect2(2000 - 150, 460 - 8, 300, 16),
		# Platform4: 中心 (3000,380) 尺寸 300x16
		Rect2(3000 - 150, 380 - 8, 300, 16),
	]
	for r in obstacles:
		var hole = PackedVector2Array([
			Vector2(r.position.x - 4, r.position.y - 4),
			Vector2(r.position.x + r.size.x + 4, r.position.y - 4),
			Vector2(r.position.x + r.size.x + 4, r.position.y + r.size.y + 4),
			Vector2(r.position.x - 4, r.position.y + r.size.y + 4),
		])
		source_geometry.add_obstruction_outline(hole)

	NavigationServer2D.bake_from_source_geometry_data(poly, source_geometry)
	region.navigation_polygon = poly
	add_child(region)
	print("  [导航] NavigationRegion 就绪")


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

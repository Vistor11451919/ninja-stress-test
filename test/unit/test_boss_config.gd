extends GutTest

## P1：Boss 阶段配置必须带忍术，Tengu 必须能发射远程投射物

const PHASE_PATHS := [
	"res://data/enemies/boss_phase_calm.tres",
	"res://data/enemies/boss_phase_angry.tres",
	"res://data/enemies/boss_phase_frenzy.tres",
]

func test_phases_have_ninja_arts():
	for path in PHASE_PATHS:
		var cfg = load(path) as BossPhaseConfig
		assert_not_null(cfg, "%s 应可加载" % path)
		if cfg:
			assert_gt(cfg.phase_ninja_arts.size(), 0, "%s 应配置 phase_ninja_arts" % path)

func test_tengu_has_projectile_scene():
	var cfg = load("res://data/enemies/tengu.tres") as EnemyConfig
	assert_not_null(cfg, "tengu 配置应可加载")
	if cfg:
		assert_not_null(cfg.projectile_scene, "Tengu 应配置 projectile_scene")
		assert_true(cfg.ranged, "Tengu 应启用 ranged")

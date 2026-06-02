extends GutTest

## EnemyConfig 资源测试 — 配置加载和默认值

func test_soldier_config_loads():
	var cfg = load("res://data/enemies/soldier.tres") as EnemyConfig
	assert_not_null(cfg, "soldier.tres 应可加载")
	if cfg:
		assert_eq(cfg.enemy_id, "soldier")
		assert_eq(cfg.max_hp, 60)
		assert_eq(cfg.attack, 8)
		assert_eq(cfg.defense, 5)


func test_ninja_config_loads():
	var cfg = load("res://data/enemies/ninja.tres") as EnemyConfig
	assert_not_null(cfg)
	if cfg:
		assert_eq(cfg.enemy_id, "ninja")
		assert_eq(cfg.chase_speed, 140)


func test_heavy_config_loads():
	var cfg = load("res://data/enemies/heavy.tres") as EnemyConfig
	assert_not_null(cfg)
	if cfg:
		assert_eq(cfg.enemy_id, "heavy")
		assert_eq(cfg.max_hp, 200)
		assert_false(cfg.ranged)


func test_archer_config_loads():
	var cfg = load("res://data/enemies/archer.tres") as EnemyConfig
	assert_not_null(cfg)
	if cfg:
		assert_eq(cfg.enemy_id, "archer")
		assert_true(cfg.ranged)


func test_floater_config_loads():
	var cfg = load("res://data/enemies/floater.tres") as EnemyConfig
	assert_not_null(cfg)
	if cfg:
		assert_eq(cfg.enemy_id, "floater")
		assert_eq(cfg.gravity, 0)


func test_enemy_template_instantiates():
	var scene = load("res://scenes/enemies/templates/enemy_template.tscn")
	assert_not_null(scene)
	var enemy = scene.instantiate()
	assert_not_null(enemy)
	assert_is(enemy, load("res://scripts/enemy_base.gd"), "应继承 EnemyBase")

extends Node2D

## 敌人 AI 测试关卡

const ENEMY_MON = preload("res://scenes/test/enemy_monitor.gd")

func _ready():
	AbilityRegistry.unlock_all()
	DataManager.set_attr("chakra", DataManager.get_attr("max_chakra", 50.0))

	var shuriken = load("res://data/ninja_arts/shuriken.tres")
	if shuriken:
		DataManager.equip_ninja_art(shuriken, 0)
	var heal = load("res://data/ninja_arts/heal.tres")
	if heal:
		DataManager.equip_ninja_art(heal, 1)

	await get_tree().process_frame
	_start_enemy_monitor()

func _start_enemy_monitor():
	var target = null
	for child in get_children():
		if child.has_method("get_stat") and child.get("config"):
			var cfg = child.config
			if cfg and cfg.enemy_id == "soldier":
				target = child
				break

	if target:
		var mon = ENEMY_MON.new()
		add_child(mon)
		mon.watch(target)
		print("  [敌人监视器] 观察: %s" % target.name)
	else:
		print("  [敌人监视器] 未找到 Soldier")

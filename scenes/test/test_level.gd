extends Node2D

## 敌人 AI 测试关卡 — 5 种敌人已在场景中放置

const MONITOR = preload("res://scenes/test/enemy_monitor.gd")

func _ready():
	AbilityRegistry.unlock_all()
	DataManager.set_attr("chakra", DataManager.get_attr("max_chakra", 50.0))

	var shuriken = load("res://data/ninja_arts/shuriken.tres")
	if shuriken:
		DataManager.equip_ninja_art(shuriken, 0)
	var heal = load("res://data/ninja_arts/heal.tres")
	if heal:
		DataManager.equip_ninja_art(heal, 1)

	# 延迟一帧，等所有敌人 _ready 完成
	await get_tree().process_frame
	_start_monitor()

func _start_monitor():
	var target = null
	for child in get_children():
		if child.has_method("get_stat") and child.get("config"):
			var cfg = child.config
			if cfg and cfg.enemy_id == "soldier":
				target = child
				break

	if target:
		var mon = MONITOR.new()
		add_child(mon)
		mon.watch(target)
		print("  监视器已启动 — 观察: %s" % target.name)
	else:
		print("  未找到 Soldier 敌人，跳过监视器")

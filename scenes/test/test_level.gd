extends Node2D

## 敌人 AI 测试关卡 — 5 种敌人已在场景中放置

func _ready():
	AbilityRegistry.unlock_all()
	DataManager.set_attr("chakra", DataManager.get_attr("max_chakra", 50.0))

	var shuriken = load("res://data/ninja_arts/shuriken.tres")
	if shuriken:
		DataManager.equip_ninja_art(shuriken, 0)
	var heal = load("res://data/ninja_arts/heal.tres")
	if heal:
		DataManager.equip_ninja_art(heal, 1)


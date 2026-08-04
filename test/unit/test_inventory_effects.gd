extends GutTest

## P1：背包 use_item 必须实际产生效果，而不是只删物品

func test_use_hp_potion_heals_and_consumes():
	DataManager.set_attr("hp", 50.0)
	InventoryManager.add_item("potion_hp", 1)
	assert_true(InventoryManager.use_item("potion_hp"), "应能使用 HP 药水")
	assert_eq(DataManager.get_attr("hp", 0.0), 100.0, "HP 药水应恢复 50 HP")
	assert_eq(InventoryManager.get_item_count("potion_hp"), 0, "使用后物品应消耗")

func test_use_chakra_potion_restores():
	DataManager.set_attr("chakra", 10.0)
	InventoryManager.add_item("potion_chakra", 1)
	assert_true(InventoryManager.use_item("potion_chakra"), "应能使用查克拉药水")
	assert_eq(DataManager.get_attr("chakra", 0.0), 40.0, "查克拉药水应恢复 30")

func test_use_item_without_item_fails():
	DataManager.set_attr("hp", 50.0)
	assert_false(InventoryManager.use_item("potion_hp"), "没有物品时不应使用成功")
	assert_eq(DataManager.get_attr("hp", 0.0), 50.0, "失败时不应回血")

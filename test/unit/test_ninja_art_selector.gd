extends GutTest

## P1：忍术选择器必须真正换装（写入 DataManager slot 0）

const SELECTOR_SCRIPT = preload("res://scenes/test/ninja_art_selector.gd")

func test_select_equips_slot_zero():
	var sel = SELECTOR_SCRIPT.new()
	add_child_autofree(sel)
	await get_tree().process_frame
	assert_gt(sel._art_resources.size(), 0, "选择器应加载到忍术")
	if sel._art_resources.is_empty():
		return
	var target = sel._art_resources[1]
	sel._select_art(1)
	var equipped = DataManager.get_equipped_ninja_art(0)
	assert_not_null(equipped, "slot 0 应被装备")
	if equipped:
		assert_same(equipped, target, "选择的忍术应写入 slot 0")

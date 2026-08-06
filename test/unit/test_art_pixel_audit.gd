extends GutTest
## 美术像素审计测试：纹理非空、无品红哨兵色、玩家/敌人精灵已挂载


func test_tile_textures_produced_and_no_magenta():
	var floor_rep := ArtAudit.analyze_texture(PixelArt.tile_texture("floor"))
	var wall_rep := ArtAudit.analyze_texture(PixelArt.tile_texture("wall"))
	var platform_rep := ArtAudit.analyze_texture(PixelArt.tile_texture("platform"))
	for rep in [floor_rep, wall_rep, platform_rep]:
		assert_gt(rep["unique_colors"], 2, "纹理应有多个颜色")
		assert_eq(rep["magenta_pixels"], 0, "不应含品红哨兵色")
	assert_true(floor_rep["palette_hits"].has("floor"), "地板调色板应命中")
	assert_true(wall_rep["palette_hits"].has("wall"), "墙壁调色板应命中")
	assert_true(platform_rep["palette_hits"].has("platform"), "平台调色板应命中")


func test_potion_portal_shrine_icons_produced():
	var potion := ArtAudit.analyze_texture(PixelArt.potion_texture(Color(0.95, 0.3, 0.35)))
	var portal := ArtAudit.analyze_texture(PixelArt.portal_texture())
	assert_gt(potion["opaque_ratio"], 0.2, "药水瓶应有实体内容")
	assert_true(potion["palette_hits"].has("potion"), "药水红应命中调色板")
	assert_true(portal["palette_hits"].has("portal"), "传送门紫应命中调色板")
	assert_gt(portal["transparent_pixels"], 0, "传送门应有透明区域")
	for type_id in [0, 1, 2]:
		var icon := ArtAudit.analyze_texture(PixelArt.shrine_icon(type_id))
		assert_true(icon["unique_colors"] >= 2, "神社图标 %d 应至少双色" % type_id)
		assert_eq(icon["magenta_pixels"], 0)
	var rest_rep := ArtAudit.analyze_texture(PixelArt.shrine_icon(1))
	assert_true(rest_rep["palette_hits"].has("shrine_rest"), "休息图标应命中绿色调色板")
	var event_rep := ArtAudit.analyze_texture(PixelArt.shrine_icon(2))
	assert_true(event_rep["palette_hits"].has("shrine_event"), "事件图标应命中紫色调色板")


func test_ninja_and_creature_textures_produced():
	var ninja := ArtAudit.analyze_texture(PixelArt.ninja_texture())
	var creature := ArtAudit.analyze_texture(PixelArt.creature_texture(Color(0.8, 0.3, 0.2)))
	assert_true(ninja["palette_hits"].has("ninja"), "忍者藏青应命中调色板")
	assert_eq(ninja["magenta_pixels"], 0)
	assert_gt(creature["unique_colors"], 3, "怪物应有身体/眼睛/描边颜色")
	assert_eq(creature["magenta_pixels"], 0)


func test_generated_floor_scene_audit_clean():
	var graph := FloorGenerator.new().generate_floor(1, 1)
	var root_node := Node2D.new()
	add_child_autofree(root_node)
	RoomPlacer.new().place(graph, root_node)
	ContentPlacer.new().fill(graph, 1)
	await get_tree().physics_frame
	var stats := ArtAudit.scene_audit(root_node)
	assert_gt(stats["sprites_with_texture"], 0, "应存在已挂纹理的 Sprite")
	assert_eq(stats["issues"], [], "场景审计不应有问题: %s" % JSON.stringify(stats["issues"]))


func test_player_gets_ninja_sprite():
	var level := preload("res://scenes/rogue/rogue_test_level.tscn").instantiate()
	add_child_autofree(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var sprite := level.player.get_node("Visuals/Sprite2D") as Sprite2D
	assert_not_null(sprite.texture, "玩家应挂忍者纹理")
	var rep := ArtAudit.analyze_texture(sprite.texture)
	assert_true(rep["palette_hits"].has("ninja"), "玩家纹理应命中忍者调色板")


func test_enemies_get_creature_sprites():
	var graph := FloorGenerator.new().generate_floor(7, 1)
	var root_node := Node2D.new()
	add_child_autofree(root_node)
	RoomPlacer.new().place(graph, root_node)
	ContentPlacer.new().fill(graph, 1)
	await get_tree().physics_frame
	var textured := 0
	var total_enemies := 0
	for room in graph.get_rooms():
		for child in room.instanced_node.get_children():
			if child is EnemyBase and child.has_node("Sprite2D"):
				total_enemies += 1
				var sprite := child.get_node("Sprite2D") as Sprite2D
				if sprite.texture != null:
					textured += 1
	assert_gt(total_enemies, 0, "楼层应有敌人")
	assert_eq(textured, total_enemies, "所有敌人都应挂占位怪纹理")

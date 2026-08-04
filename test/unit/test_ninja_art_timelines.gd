extends GutTest

## P0：healing_aura / ice_wall / summon_decoy 三个 timeline 必须配置可加载的 scene

const TIMELINE_PATHS := [
	"res://data/ninja_arts/timelines/healing_aura_timeline.tres",
	"res://data/ninja_arts/timelines/ice_wall_timeline.tres",
	"res://data/ninja_arts/timelines/summon_decoy_timeline.tres",
]

func test_three_timelines_have_scene():
	for path in TIMELINE_PATHS:
		var tl = load(path) as NinjaArtTimeline
		assert_not_null(tl, "%s 应可加载" % path)
		if tl == null:
			continue
		assert_gt(tl.steps.size(), 0, "%s 应有步骤" % path)
		if tl.steps.is_empty():
			continue
		var step = tl.steps[0] as SkillStep
		var scene_path: String = step.params.get("scene", "")
		assert_false(scene_path.is_empty(), "%s 应配置 scene" % path)
		assert_not_null(load(scene_path), "%s 的 scene 应可加载: %s" % [path, scene_path])

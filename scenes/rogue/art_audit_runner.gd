extends SceneTree
## 美术审计运行器 — 窗口模式运行（不要 --headless）
## 用法: godot --path . -s res://scenes/rogue/art_audit_runner.gd
## 流程: 生成 3 个种子楼层 → 逐房间传送玩家截图 → 像素分析 → 机器人试玩（120 秒）→ 场景树审计 → 汇总

const SEEDS := [111, 222, 333]
const BOT_SEED := 444
const OUT_DIR := "/tmp/rogue_art_shots"

var _seed_index := 0
var _level: Node = null
var _bot: Node = null
var _room_queue: Array = []
var _room_index := 0
var _frames := 0
var _state := ""
var _reports: Array = []
var _failures := 0
var _bot_audit_frames := 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	root.title = "肉鸽美术审计"
	root.size = Vector2i(1280, 720)
	_start_seed()


func _process(_delta: float) -> bool:
	match _state:
		"start_wait":
			_frames += 1
			if _frames >= 12:
				_capture("start")
				_build_room_queue()
				_state = "room_wait"
				_frames = 0
		"room_wait":
			_frames += 1
			if _frames >= 8:
				_capture("room_%s" % _room_queue[_room_index].template.template_name)
				_room_index += 1
				if _room_index >= _room_queue.size():
					_state = "teardown"
				else:
					_teleport_to(_room_queue[_room_index])
					_frames = 0
		"teardown":
			_teardown_level()
			_start_seed()
		"bot_play":
			_bot_audit_frames += 1
			if _bot_audit_frames % 600 == 0:
				_audit_and_print()
			if _bot != null and _bot.is_done:
				_audit_and_print()
				print("[ART] 机器人试玩结束: ", JSON.stringify(_bot.metrics))
				_finish()
			elif _bot_audit_frames > 7200:
				_bot._finish()
	return false


func _start_seed() -> void:
	if _seed_index >= SEEDS.size():
		_run_bot_playtest()
		return
	var seed_value: int = SEEDS[_seed_index]
	_level = load("res://scenes/rogue/rogue_test_level.tscn").instantiate()
	_level.seed_value = seed_value
	root.add_child(_level)
	_seed_index += 1
	_state = "start_wait"
	_frames = 0
	_room_queue = []
	_room_index = 0
	print("[ART] seed=%d 楼层已生成，开始截图审计" % seed_value)


func _build_room_queue() -> void:
	if _level == null or _level._last_graph == null:
		return
	var seen := {}
	for room in _level._last_graph.get_rooms():
		var type_id: int = room.template.room_type
		if seen.has(type_id):
			continue
		seen[type_id] = true
		_room_queue.append(room)
	_room_index = 0
	if not _room_queue.is_empty():
		_teleport_to(_room_queue[0])


func _teleport_to(room) -> void:
	if _level == null or _level.player == null:
		return
	var rect: Rect2 = room.template.room_rect
	_level.player.global_position = room.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.72)


func _capture(name: String) -> void:
	if _level == null:
		return
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		print("[ART] 截图失败：headless 模式不支持截屏")
		return
	var path := "%s/seed%d_%s.png" % [OUT_DIR, SEEDS[_seed_index - 1], name]
	img.save_png(path)
	var report := ArtAudit.analyze_image(img)
	report["file"] = path
	_reports.append(report)
	print("[ART] %s: %s" % [name, JSON.stringify(report)])
	if report["unique_colors"] < 4 or report["magenta_pixels"] > 0:
		_failures += 1


func _audit_and_print() -> void:
	if _level == null:
		return
	var stats := ArtAudit.scene_audit(_level)
	print("[ART] scene_audit: ", JSON.stringify(stats))
	if not (stats["issues"] as Array).is_empty():
		_failures += (stats["issues"] as Array).size()


func _run_bot_playtest() -> void:
	_state = "bot_play"
	_level = load("res://scenes/rogue/rogue_test_level.tscn").instantiate()
	_level.seed_value = BOT_SEED
	root.add_child(_level)
	_bot = load("res://scenes/rogue/playtest_bot.gd").new()
	_bot.seed_value = BOT_SEED
	_bot.god_mode = true
	_level.add_child(_bot)
	_bot_audit_frames = 0
	print("[ART] 机器人试玩（seed=%d, 无敌, 上限 120 秒）" % BOT_SEED)


func _teardown_level() -> void:
	if _bot != null:
		_bot.queue_free()
		_bot = null
	if _level != null:
		_level.queue_free()
		_level = null


func _finish() -> void:
	print("[ART] 审计汇总: 截图 %d 张, 失败 %d" % [_reports.size(), _failures])
	for report in _reports:
		print("  ", report.get("file", "?"), " colors=", report.get("unique_colors", 0), " magenta=", report.get("magenta_pixels", 0))
	quit(1 if _failures > 0 else 0)

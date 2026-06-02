extends Node

## 忍术监视器 — 追踪忍术执行全流程（查克拉、冷却、Timeline、发射）

var _player: Node = null
var _last_state: String = ""
var _pending_art: String = ""

func watch(player: Node):
	_player = player
	_last_state = _get_player_state()
	print("═══════════════════════════════════════════")
	print("  忍术监视器已启动")
	print("  查克拉: %.0f/%.0f" % [DataManager.get_attr("chakra"), DataManager.get_attr("max_chakra")])
	print("───────────────────────────────────────────")

	# 监听技能完成
	var exe = player.get_node_or_null("SkillExecutor")
	if exe and not exe.skill_finished.is_connected(_on_skill_finished):
		exe.skill_finished.connect(_on_skill_finished)

func _get_player_state() -> String:
	if not _player or not is_instance_valid(_player):
		return "?"
	var sm = _player.get_node_or_null("StateMachine")
	return sm.get_current_state_name() if sm else "?"

func _process(_delta):
	if not _player or not is_instance_valid(_player):
		return
	var cur = _get_player_state()

	if cur != _last_state:
		if cur == "NinjaArt":
			# 刚进入忍术状态 → 打印上下文
			_print_enter_context()
		elif _last_state == "NinjaArt":
			# 离开忍术状态
			_print_exit_context(cur)
		_last_state = cur

func _print_enter_context():
	var chakra = DataManager.get_attr("chakra")
	var max_ch = DataManager.get_attr("max_chakra")
	var slot0 = DataManager.get_equipped_ninja_art(0)
	var slot1 = DataManager.get_equipped_ninja_art(1)

	_pending_art = ""
	var art = slot0 if slot0 else slot1
	if art:
		_pending_art = art.art_id
		var cost = art.chakra_cost
		var cd = art.cooldown
		var cast = art.cast_time
		var tl = art.data_packet.get("timeline", "无")
		var has_chakra = chakra >= cost

		print("  ◆ 尝试释放: %s (id=%s)" % [art.art_name, art.art_id])
		print("    查克拉: %.0f/%.0f (需要: %d → %s)" % [chakra, max_ch, cost,
			"足够" if has_chakra else "不足 ✗"])
		print("    冷却: %.1fs  前摇: %.2fs" % [cd, cast])
		print("    Timeline: %s" % tl)
		if not has_chakra:
			print("    → 失败原因: 查克拉不足")
	else:
		print("  ◆ 进入 NinjaArt 但未装备忍术")
		print("    → 失败原因: 无忍术")

func _print_exit_context(target_state: String):
	if target_state == "Idle" or target_state == "Fall":
		var chakra = DataManager.get_attr("chakra")
		print("  ← 结束 (→ %s)  查克拉: %.0f" % [target_state, chakra])
	_pending_art = ""

func _on_skill_finished(art_id: String):
	var chakra = DataManager.get_attr("chakra")
	print("  ✔ 技能完成: %s  查克拉: %.0f" % [art_id, chakra])

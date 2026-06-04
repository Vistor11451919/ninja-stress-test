extends Node

## Oni 监视器 — 追踪双阶段近战行为 + 忍术切换

var _target: Node = null
var _last_state: String = ""
var _last_hp: float = -1.0
var _last_pos: Vector2 = Vector2.ZERO
var _frame: int = 0

func watch(enemy: Node):
	_target = enemy
	_last_state = _get_state()
	_last_hp = enemy.hp
	_last_pos = enemy.global_position
	_print_header()

	if EventBus.damage_dealt.is_connected(_on_damage_dealt):
		EventBus.damage_dealt.disconnect(_on_damage_dealt)
	EventBus.damage_dealt.connect(_on_damage_dealt)
	if EventBus.entity_health_changed.is_connected(_on_health_changed):
		EventBus.entity_health_changed.disconnect(_on_health_changed)
	EventBus.entity_health_changed.connect(_on_health_changed)

func _get_state() -> String:
	if _target and _target._sm:
		return _target._sm.get_current_state_name()
	return "?"

func _print_header():
	print("═══════════════════════════════════════════")
	print("  Oni: eid=%d  HP=%.0f/%.0f  ATK=%.0f  DEF=%.0f" % [
		_target.entity_id, _target.hp, _target.max_hp,
		_target.config.attack if _target.config else 0,
		_target.config.defense if _target.config else 0])
	print("  忍术: wind_slash + summon_decoy（双阶段）")
	print("───────────────────────────────────────────")

func _process(_delta):
	_frame += 1
	if not _target or not is_instance_valid(_target):
		if _target:
			print("  ═══ 死亡 ═══")
			_target = null
		return

	var cur = _get_state()
	if cur != _last_state:
		print("  [%06d] 状态: %s → %s" % [_frame, _last_state, cur])
		_last_state = cur

	var hp = _target.hp
	if hp != _last_hp:
		print("  [%06d] HP: %.0f → %.0f  (-%.0f)" % [_frame, _last_hp, hp, _last_hp - hp])
		_last_hp = hp

	var pos = _target.global_position
	if pos.distance_to(_last_pos) > 2.0:
		var vel = _target.velocity
		var jump = ""
		if vel.y < -50:
			jump = "  JUMP"
		print("  [%06d] %s  pos=(%.0f,%.0f)  vel=(%+.1f,%+.1f)%s" % [
			_frame, cur, pos.x, pos.y, vel.x, vel.y, jump])
		_last_pos = pos

	# 忍术完成信号
	if not _target.ninja_art_finished.is_connected(_on_ninja_art_finished):
		_target.ninja_art_finished.connect(_on_ninja_art_finished)

	# 跳跃检测
	if _target.is_on_floor():
		pass  # 落地复位

func _on_ninja_art_finished(art_id: String):
	print("  [%06d] 忍术完成: %s" % [_frame, art_id])

func _on_damage_dealt(caster_id: int, target_id: int, damage: float, data: Dictionary):
	if not _target or not is_instance_valid(_target):
		return
	if target_id != _target.entity_id:
		return
	print("  [%06d] 受击 -%.0fHP" % [_frame, damage])

func _on_health_changed(entity_id: int, old_hp: float, new_hp: float):
	if not _target or not is_instance_valid(_target):
		return
	if entity_id != _target.entity_id:
		return
	if new_hp <= 0:
		print("  ═══ 死亡 (HP=0) ═══")

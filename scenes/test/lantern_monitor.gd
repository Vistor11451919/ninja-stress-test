extends Node

## Lantern 监视器 — 完整追踪：状态/HP/位置/速度/碰撞/障碍

var _target: Node = null
var _last_state: String = ""
var _last_hp: float = -1.0
var _last_pos: Vector2 = Vector2.ZERO
var _last_vel: Vector2 = Vector2.ZERO
var _player: Node = null
var _frame: int = 0

func watch(enemy: Node):
	_target = enemy
	_last_state = _get_state()
	_last_hp = enemy.hp
	_last_pos = enemy.global_position
	_last_vel = enemy.velocity
	_print_header()

	if EventBus.damage_dealt.is_connected(_on_damage_dealt):
		EventBus.damage_dealt.disconnect(_on_damage_dealt)
	EventBus.damage_dealt.connect(_on_damage_dealt)
	if EventBus.entity_health_changed.is_connected(_on_health_changed):
		EventBus.entity_health_changed.disconnect(_on_health_changed)
	EventBus.entity_health_changed.connect(_on_health_changed)

	for child in get_tree().get_nodes_in_group("player"):
		_player = child
		break

func _get_state() -> String:
	if _target and _target._sm:
		return _target._sm.get_current_state_name()
	return "?"

func _print_header():
	var cfg = _target.config
	print("═══════════════════════════════════════════")
	print("  Lantern: eid=%d  HP=%d/%d  ATK=%d" % [
		_target.entity_id, _target.hp, _target.max_hp, cfg.attack if cfg else 0])
	print("  重力=%.0f  chase_speed=%d  detection=%.0f" % [
		cfg.gravity if cfg else 0, cfg.chase_speed if cfg else 70, cfg.detection_radius if cfg else 250])
	print("───────────────────────────────────────────")

func _process(_delta):
	_frame += 1
	if not _target or not is_instance_valid(_target):
		if _target:
			print("  ═══ 死亡 (eid=%d) ═══" % _target.entity_id)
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

	# 位置 + 速度变化报告
	var pos = _target.global_position
	var vel = _target.velocity
	var pos_changed = pos.distance_to(_last_pos) > 1.0
	var vel_changed = vel.distance_to(_last_vel) > 1.0

	if pos_changed or vel_changed:
		var rel = ""
		var grounded = ""
		if _player and is_instance_valid(_player):
			var rel_y = _player.global_position.y - pos.y
			rel = "  relY=%+.0f" % rel_y
			var on_floor = true
			if _target.has_method("is_on_floor"):
				on_floor = _target.is_on_floor()

		print("  [%06d] %s  pos=(%.0f,%.0f)  vel=(%+.1f,%+.1f)%s%s" % [
			_frame, cur, pos.x, pos.y, vel.x, vel.y, rel,
			"  BLOCKED" if (_target.is_on_wall() or _target.is_on_ceiling()) else ""])
		_last_pos = pos
		_last_vel = vel

	# 玩家检测状态
	if _player and is_instance_valid(_player):
		var pdist = _target.global_position.distance_to(_player.global_position)
		var detected = _target.player_detected
		var p_entity = _target.player_entity != null
		if pdist > 10 and _frame % 60 == 0:
			print("  [%06d]  det=%s  pEnt=%s  dist=%.0f  detectRange=%.0f" % [
				_frame, str(detected), str(p_entity), pdist,
				_target.config.detection_radius if _target.config else 250])


func _on_damage_dealt(caster_id: int, target_id: int, damage: float, data: Dictionary):
	if not _target or not is_instance_valid(_target):
		return
	if target_id != _target.entity_id:
		return
	var element = data.get("element", "physical")
	print("  [%06d] 受击 -%.0fHP  element=%s  caster=%d" % [_frame, damage, element, caster_id])

func _on_health_changed(entity_id: int, old_hp: float, new_hp: float):
	if not _target or not is_instance_valid(_target):
		return
	if entity_id != _target.entity_id:
		return
	if new_hp <= 0:
		print("  ═══ 死亡 (HP=0) ═══")

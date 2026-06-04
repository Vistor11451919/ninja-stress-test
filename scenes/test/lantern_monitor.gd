extends Node

## Lantern 监视器 — 观察 Lantern 浮空行为 + 射击 + 状态切换

var _target: Node = null
var _last_state: String = ""
var _last_hp: float = -1.0
var _last_pos_y: float = 0.0
var _player: Node = null

func watch(enemy: Node):
	_target = enemy
	_last_state = _get_state()
	_last_hp = enemy.hp
	_last_pos_y = enemy.global_position.y
	_print_header()

	if EventBus.damage_dealt.is_connected(_on_damage_dealt):
		EventBus.damage_dealt.disconnect(_on_damage_dealt)
	EventBus.damage_dealt.connect(_on_damage_dealt)
	if EventBus.entity_health_changed.is_connected(_on_health_changed):
		EventBus.entity_health_changed.disconnect(_on_health_changed)
	EventBus.entity_health_changed.connect(_on_health_changed)

	# 找到玩家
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
	print("  Lantern: entity_id=%d" % _target.entity_id)
	print("  HP: %.0f/%.0f  ATK: %.0f  重力: %.0f" % [_target.hp, _target.max_hp,
		cfg.attack if cfg else 0, cfg.gravity if cfg else 980])
	print("  位置: (%.0f, %.0f)" % [_target.global_position.x, _target.global_position.y])
	print("───────────────────────────────────────────")

func _process(_delta):
	if not _target or not is_instance_valid(_target):
		if _target:
			print("  ═══ Lantern 已击败 ═══")
			_target = null
		return

	# 状态变化
	var cur = _get_state()
	if cur != _last_state:
		print("  [状态] %s -> %s" % [_last_state, cur])
		_last_state = cur

	# HP 变化
	var hp = _target.hp
	if hp != _last_hp:
		print("  [HP]   %.0f -> %.0f  (-%.0f)" % [_last_hp, hp, _last_hp - hp])
		_last_hp = hp

	# 浮空高度监测
	var dy = _target.global_position.y - _last_pos_y
	if abs(dy) > 5.0:
		print("  [Y]    %.0f -> %.0f  (Δ%.0f)" % [_last_pos_y, _target.global_position.y, dy])
		_last_pos_y = _target.global_position.y

	# 玩家相对位置
	if _player and is_instance_valid(_player):
		var rel_y = _player.global_position.y - _target.global_position.y
		if abs(rel_y) > 20.0:
			print("  [高度] 玩家头上 %.0fpx" % rel_y)

func _on_damage_dealt(caster_id: int, target_id: int, damage: float, data: Dictionary):
	if not _target or not is_instance_valid(_target):
		return
	if target_id != _target.entity_id:
		return
	var element = data.get("element", "physical")
	print("  [受击] -%.0f HP  element=%s  caster=%d" % [damage, element, caster_id])

func _on_health_changed(entity_id: int, old_hp: float, new_hp: float):
	if not _target or not is_instance_valid(_target):
		return
	if entity_id != _target.entity_id:
		return
	if new_hp <= 0:
		print("  ═══ 死亡 ═══")

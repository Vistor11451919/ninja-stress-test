extends Node

## 敌人行动监视器 — 观察状态转换 + 伤害结算
## 挂到测试关卡场景中即可使用

var _target: Node = null
var _last_state: String = ""
var _last_hp: float = -1.0

func watch(enemy: Node):
	_target = enemy
	_last_state = enemy._sm.get_current_state_name()
	_last_hp = enemy.hp
	_print_header()

	# 连接 EventBus 伤害信号
	if EventBus.damage_dealt.is_connected(_on_damage_dealt):
		EventBus.damage_dealt.disconnect(_on_damage_dealt)
	EventBus.damage_dealt.connect(_on_damage_dealt)
	if EventBus.entity_health_changed.is_connected(_on_health_changed):
		EventBus.entity_health_changed.disconnect(_on_health_changed)
	EventBus.entity_health_changed.connect(_on_health_changed)

func _print_header():
	var cfg = _target.config
	print("═══════════════════════════════════════════")
	print("  监视: %s (entity_id=%d)" % [cfg.display_name if cfg else "?", _target.entity_id])
	print("  HP: %d/%d  攻击: %.0f  防御: %.0f" % [_target.hp, _target.max_hp,
		cfg.attack if cfg else 0, cfg.defense if cfg else 0])
	print("───────────────────────────────────────────")

func _process(_delta):
	if not _target or not is_instance_valid(_target):
		return
	# 监听状态转换
	var cur = _target._sm.get_current_state_name()
	if cur != _last_state:
		print("  [状态] %s → %s" % [_last_state, cur])
		_last_state = cur

func _on_damage_dealt(caster_id: int, target_id: int, damage: float, data: Dictionary):
	if not _target or not is_instance_valid(_target):
		return
	if target_id != _target.entity_id:
		return
	var element = data.get("element", "physical")
	var formula = data.get("formula_id", "default")
	print("  [受击] -%d HP  element=%s  formula=%s  caster=%d" % [damage, element, formula, caster_id])

func _on_health_changed(entity_id: int, old_hp: float, new_hp: float):
	if not _target or not is_instance_valid(_target):
		return
	if entity_id != _target.entity_id:
		return
	print("  [HP]   %.0f → %.0f  (%+.0f)" % [old_hp, new_hp, new_hp - old_hp])
	if new_hp <= 0:
		print("  ═══ 死亡 ═══")

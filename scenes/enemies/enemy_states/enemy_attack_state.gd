class_name EnemyAttackState
extends State

enum Phase { CASTING, EXECUTING, DONE }

var _locked_dir: int = 1
var _timer: float = 0.0
var _duration: float = 0.5
var _hitbox_active: bool = false
var _phase: int = Phase.DONE
var _current_art: Resource = null

func enter(_prev_state: String, _params: Dictionary = {}):
	var enemy = _actor
	enemy.velocity.x = 0
	_locked_dir = enemy.facing_direction
	_timer = 0.0
	_phase = Phase.CASTING
	_current_art = null

	# 忍术选择：Boss 阶段 arts > config.ninja_arts > config.ninja_art > 回退到硬编码
	var art = _select_ninja_art(enemy)
	if art:
		_current_art = art
		var cast_time = _art_float(art, "cast_time", 0.0)
		if cast_time > 0.0:
			_timer = 0.0
			_duration = cast_time
			# 播放前摇动画
			var anim = _art_str(art, "cast_animation", "ninja_art_cast")
			enemy._visual.add_mark("anim", 3, {"name": anim})
		else:
			# cast_time=0 直接执行
			_start_ninja_art(enemy, art)
	else:
		# 回退到硬编码攻击
		_phase = Phase.EXECUTING
		_use_legacy_attack(enemy)

func physics_update(delta: float):
	var enemy = _actor

	if enemy.gravity_amount > 0:
		enemy.velocity.y += enemy.gravity_amount * delta
	enemy.velocity.x = move_toward(enemy.velocity.x, 0, 500 * delta)

	match _phase:
		Phase.CASTING:
			_timer += delta
			if _timer >= _duration and _current_art:
				_start_ninja_art(enemy, _current_art)

		Phase.EXECUTING:
			_timer += delta
			if _timer >= _duration:
				enemy.start_attack_cooldown()
				_sm.transition_to("Chase")
			if _hitbox_active and _timer >= 0.2:
				_disable_hitbox(enemy)

		Phase.DONE:
			pass  # 等待 ninja_art_finished 信号触发转换


func exit():
	var enemy = _actor as EnemyBase
	if enemy:
		enemy.cancel_ninja_art()
		if enemy.ninja_art_finished.is_connected(_on_ninja_art_finished):
			enemy.ninja_art_finished.disconnect(_on_ninja_art_finished)
	_disable_hitbox(_actor)


# ========== 忍术逻辑 ==========

## 选择当前使用的忍术（距离感知 + 权重）
func _select_ninja_art(enemy) -> Resource:
	var arts: Array = []
	if "_current_ninja_arts" in enemy and enemy._current_ninja_arts.size() > 0:
		arts = enemy._current_ninja_arts
	elif enemy.config and enemy.config.ninja_arts and enemy.config.ninja_arts.size() > 0:
		arts = enemy.config.ninja_arts
	elif enemy.config and enemy.config.ninja_art:
		var single = enemy.config.ninja_art
		if single and _can_use_art(enemy, single):
			return single
	else:
		return null

	return _pick_weighted_art(enemy, arts)


## 带权重的忍术选择
func _pick_weighted_art(enemy, arts: Array) -> Resource:
	var now = Time.get_ticks_msec() / 1000.0
	var dist = 99999.0
	if enemy.player_entity:
		dist = enemy.global_position.distance_to(enemy.player_entity.global_position)

	var weighted: Array[Dictionary] = []  # [{art, weight}]
	for a in arts:
		if not _can_use_art(enemy, a):
			continue
		var art_id = _art_str(a, "art_id", "")
		var weight = 1.0

		# 距离权重
		if art_id == "teleport":
			# 远距离 → 高权重瞬移贴近
			weight = 1.0 + clamp(dist / 100.0, 0, 3.0)
		elif art_id == "smoke":
			# 近距离 → 高权重放烟
			if dist < 80.0:
				weight = 3.0
			else:
				weight = max(0.1, 1.0 - dist / 200.0)

		# 避免连续同一忍术
		if art_id == enemy._last_art_id:
			weight *= 0.3

		weighted.append({"art": a, "weight": weight, "id": art_id})

	if weighted.is_empty():
		return null

	# 加权随机
	var total = 0.0
	for w in weighted:
		total += w["weight"]
	var roll = randf() * total
	var acc = 0.0
	for w in weighted:
		acc += w["weight"]
		if roll <= acc:
			enemy._last_art_id = w["id"]
			return w["art"]
	return weighted[-1]["art"]


## 检查忍术是否可用（冷却 + 有效）
func _can_use_art(enemy, art: Resource) -> bool:
	if not art or not art.has_method("get"):
		return false
	var art_id = _art_str(art, "art_id", "")
	if art_id.is_empty():
		return true
	var cd_until = enemy._ninja_art_cooldowns.get(art_id, 0.0)
	return Time.get_ticks_msec() / 1000.0 >= cd_until


## 启动忍术执行
func _start_ninja_art(enemy, art: Resource):
	_phase = Phase.EXECUTING
	_duration = 999.0

	enemy.ninja_art_finished.connect(_on_ninja_art_finished, CONNECT_ONE_SHOT)

	# 烟雾弹后设撤退定时器
	var art_id = _art_str(art, "art_id", "")
	if art_id == "smoke":
		enemy._retreat_timer = 3.0

	# 执行忍术
	if not enemy.use_ninja_art(art):
		# 执行失败 → 直接回 Chase
		enemy.start_attack_cooldown()
		_sm.transition_to("Chase")


## 忍术完成回调
func _on_ninja_art_finished(_art_id: String):
	if not _actor or not is_instance_valid(_actor):
		return
	var enemy = _actor
	if enemy._sm.get_current_state_name() != "Attack":
		return
	_phase = Phase.DONE
	enemy.start_attack_cooldown()
	_sm.transition_to("Chase")


# ========== 旧版硬编码攻击（回退） ==========

func _use_legacy_attack(enemy):
	_timer = 0.0
	var use_ranged = enemy.config and enemy.config.ranged
	if not use_ranged and "_current_attack_patterns" in enemy:
		use_ranged = "projectile" in enemy._current_attack_patterns
	if use_ranged:
		_duration = 0.3
		_legacy_ranged(enemy)
	else:
		_duration = 0.5
		_legacy_melee(enemy)


func _legacy_melee(enemy):
	enemy.set_facing(_locked_dir)
	enemy._hitbox.damage = enemy.config.attack if enemy.config else 10.0
	enemy._hitbox.reset()
	enemy._hitbox.set_deferred("monitoring", true)
	var hs = enemy._hitbox.get_node_or_null("CollisionShape2D")
	if hs:
		hs.set_deferred("disabled", false)
	_hitbox_active = true


func _legacy_ranged(enemy):
	var scene = enemy.config.projectile_scene if enemy.config else null
	if not scene:
		_sm.transition_to("Chase")
		return
	if not enemy.player_entity:
		_sm.transition_to("Chase")
		return

	var proj = scene.instantiate() as Node2D
	if not proj:
		return
	var spawn_pos = enemy.global_position + Vector2(enemy.facing_direction * 20, -8)
	proj.global_position = spawn_pos
	var dir = (enemy.player_entity.global_position - enemy.global_position).normalized()
	dir.y = 0.0
	if dir == Vector2.ZERO:
		dir = Vector2(enemy.facing_direction, 0)
	var world = get_tree().current_scene
	if world == null:
		world = get_tree().root
	# 信号回调（physics flush）中 add_child 会触发 shape 状态变更报错，延迟到帧末
	world.call_deferred("add_child", proj)
	if proj.has_method("launch"):
		var homing_target = enemy.player_entity if enemy.config and enemy.config.homing else null
		proj.call_deferred("launch", dir, enemy.config.projectile_speed, enemy.entity_id, enemy.config.attack,
			homing_target, enemy.config.homing_strength if enemy.config else 2.0)


func _disable_hitbox(enemy):
	if not is_instance_valid(enemy):
		return
	enemy._hitbox.set_deferred("monitoring", false)
	var hs = enemy._hitbox.get_node_or_null("CollisionShape2D")
	if hs:
		hs.set_deferred("disabled", true)
	_hitbox_active = false


# ========== Resource 安全读取辅助 ==========
func _art_str(art: Resource, key: String, dflt: String = "") -> String:
	var v = art.get(key)
	return str(v) if v != null else dflt

func _art_float(art: Resource, key: String, dflt: float = 0.0) -> float:
	var v = art.get(key)
	return float(v) if v != null else dflt

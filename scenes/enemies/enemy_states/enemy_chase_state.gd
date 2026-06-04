class_name EnemyChaseState
extends State

var _jump_cooldown: float = 0.0

func exit():
	_actor.velocity = Vector2.ZERO

func enter(_prev_state: String, _params: Dictionary = {}):
	_actor.velocity.x = 0

func physics_update(delta: float):
	var enemy = _actor

	if enemy.gravity_amount > 0:
		enemy.velocity.y += enemy.gravity_amount * delta

	_jump_cooldown = max(0, _jump_cooldown - delta)

	if not enemy.player_detected or not enemy.player_entity:
		_sm.transition_to("Patrol")
		return

	var target = enemy.player_entity
	var dist = enemy.global_position.distance_to(target.global_position)
	var detect = enemy.config.detection_radius if enemy.config else 200.0
	var atk = enemy.config.attack_radius if enemy.config else 40.0

	if dist > detect:
		_sm.transition_to("Patrol")
		return

	if enemy.gravity_amount == 0:
		_floating_chase(enemy, target, delta, atk)
	else:
		_ground_chase(enemy, target, delta, atk, detect)


# ===== 浮空 Chase =====

func _floating_chase(enemy, target: Node, delta: float, atk: float):
	var dir_x = sign(target.global_position.x - enemy.global_position.x)
	enemy.set_facing(dir_x)

	if enemy._nav and enemy._nav.is_inside_tree():
		var agent = enemy._nav
		var target_pos = target.global_position + Vector2(0, -120)
		agent.target_position = target_pos

		if agent.is_navigation_finished():
			enemy.velocity = Vector2.ZERO
		else:
			var next_pos = agent.get_next_path_position()
			var move_dir = (next_pos - enemy.global_position).normalized()
			var speed = enemy.config.chase_speed if enemy.config else 70.0
			enemy.velocity = move_dir * speed
	else:
		var target_pos = target.global_position + Vector2(0, -120)
		var dir = (target_pos - enemy.global_position).normalized()
		var speed = enemy.config.chase_speed if enemy.config else 70.0
		enemy.velocity = dir * speed

	if enemy.global_position.distance_to(target.global_position) <= atk and enemy.can_attack():
		_sm.transition_to("Attack")
		return
	if enemy.config and enemy.config.ranged and enemy.global_position.distance_to(target.global_position) < atk * 0.3:
		enemy.velocity.x = -dir_x * (enemy.config.chase_speed if enemy.config else 70.0)


# ===== 地面 Chase + 跳跃 AI =====

var _jump_pending: bool = false
var _blocked_frames: int = 0

func _ground_chase(enemy, target: Node, _delta: float, atk: float, detect: float):
	# 撤退状态 → 远离玩家，不攻击
	if enemy._retreat_timer > 0:
		enemy._retreat_timer -= _delta
		var away_dir = -sign(target.global_position.x - enemy.global_position.x)
		enemy.set_facing(away_dir)
		var speed = enemy.config.chase_speed if enemy.config else 100.0
		enemy.velocity.x = away_dir * speed * 0.7
		if away_dir == 0:
			enemy.velocity.x = speed * 0.7  # 随便找个方向跑
		return

	var dir = sign(target.global_position.x - enemy.global_position.x)
	enemy.set_facing(dir)

	_update_raycasts(enemy, dir)

	var should_jump = _should_jump(enemy, target)
	if should_jump and _jump_cooldown <= 0 and enemy.is_on_floor():
		_jump_pending = true
		_jump_cooldown = 1.5
		var jump_vel = _calc_jump_velocity(enemy, target)
		enemy.velocity.y = jump_vel
		var speed = enemy.config.chase_speed if enemy.config else 100.0
		enemy.velocity.x = dir * speed * 0.8
		return

	var dx = target.global_position.x - enemy.global_position.x
	var dy = target.global_position.y - enemy.global_position.y
	var in_attack_range = abs(dx) <= atk and abs(dy) <= atk * 0.5
	if in_attack_range and enemy.can_attack():
		_sm.transition_to("Attack")
		return

	var speed = enemy.config.chase_speed if enemy.config else 100.0
	enemy.velocity.x = dir * speed

	if enemy.config and enemy.config.ranged and abs(dx) < atk * 0.3:
		enemy.velocity.x = -dir * speed

	if abs(enemy.velocity.x) > speed:
		enemy.velocity.x = move_toward(enemy.velocity.x, dir * speed, 500 * _delta)


## 更新前方 RayCast2D 方向匹配面朝方向
func _update_raycasts(enemy, dir: int):
	var wr = enemy.get_node_or_null("WallRay")
	var er = enemy.get_node_or_null("EdgeRay")
	if wr:
		wr.target_position = Vector2(dir * 20, 0)
		wr.force_raycast_update()
	if er:
		er.target_position = Vector2(dir * 24, 20)
		er.force_raycast_update()


## 判断是否需要跳跃
func _should_jump(enemy, target: Node) -> bool:
	# 1. 墙体阻挡
	var wr = enemy.get_node_or_null("WallRay")
	if wr and wr.is_colliding():
		return true

	# 2. 前方悬崖
	var er = enemy.get_node_or_null("EdgeRay")
	if er and not er.is_colliding():
		return true

	# 3. 玩家在高处（Y 差 > 32px）
	var dy = target.global_position.y - enemy.global_position.y
	if dy < -32.0 and abs(target.global_position.x - enemy.global_position.x) < 100:
		return true

	return false


## 计算跳跃初速度（到达目标高度所需）
func _calc_jump_velocity(enemy, target: Node) -> float:
	var dy = enemy.global_position.y - target.global_position.y
	var needed_height = max(dy + 16, 48.0)  # 至少跳 48px
	var gravity = enemy.gravity_amount if enemy.gravity_amount > 0 else 980.0
	# v = -sqrt(2 * g * h)
	return -sqrt(2.0 * gravity * needed_height)

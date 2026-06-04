class_name EnemyChaseState
extends State

func exit():
	_actor.velocity = Vector2.ZERO

func enter(_prev_state: String, _params: Dictionary = {}):
	_actor.velocity.x = 0

func physics_update(delta: float):
	var enemy = _actor

	if enemy.gravity_amount > 0:
		enemy.velocity.y += enemy.gravity_amount * delta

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


func _floating_chase(enemy, target: Node, delta: float, atk: float):
	var dir_x = sign(target.global_position.x - enemy.global_position.x)
	enemy.set_facing(dir_x)

	# —— NavigationAgent2D 绕障 ——
	if enemy._nav and enemy._nav.is_inside_tree():
		var agent = enemy._nav

		# 更新目标位置
		var target_pos = target.global_position + Vector2(0, -120)
		agent.target_position = target_pos

		if agent.is_navigation_finished():
			# 已到达目标附近 → 悬停
			enemy.velocity = Vector2.ZERO
		else:
			# 沿路径移动
			var next_pos = agent.get_next_path_position()
			var move_dir = (next_pos - enemy.global_position).normalized()
			var speed = enemy.config.chase_speed if enemy.config else 70.0
			enemy.velocity = move_dir * speed
	else:
		# 无 Agent 回退：直线追踪
		var speed = enemy.config.chase_speed if enemy.config else 70.0
		var target_pos = target.global_position + Vector2(0, -120)
		var dir = (target_pos - enemy.global_position).normalized()
		enemy.velocity = dir * speed
		# 垂直阻尼避免来回弹
		if abs(enemy.velocity.y) < 5:
			enemy.velocity.y = move_toward(enemy.velocity.y, 0, 100 * delta)

	# 攻击判定
	if enemy.global_position.distance_to(target.global_position) <= atk and enemy.can_attack():
		_sm.transition_to("Attack")
		return

	if enemy.config and enemy.config.ranged and enemy.global_position.distance_to(target.global_position) < atk * 0.3:
		enemy.velocity.x = -dir_x * (enemy.config.chase_speed if enemy.config else 70.0)


func _ground_chase(enemy, target: Node, delta: float, atk: float, detect: float):
	var dir = sign(target.global_position.x - enemy.global_position.x)
	enemy.set_facing(dir)

	if enemy.global_position.distance_to(target.global_position) <= atk and enemy.can_attack():
		_sm.transition_to("Attack")
		return

	var speed = enemy.config.chase_speed if enemy.config else 100.0
	enemy.velocity.x = dir * speed

	if enemy.config and enemy.config.ranged and enemy.global_position.distance_to(target.global_position) < atk * 0.5:
		enemy.velocity.x = -dir * speed

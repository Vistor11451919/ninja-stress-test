class_name EnemyChaseState
extends State

var _float_target_y: float = 0.0

func enter(_prev_state: String, _params: Dictionary = {}):
	_actor.velocity.x = 0
	if _actor.gravity_amount == 0 and _actor.player_entity:
		_float_target_y = _actor.player_entity.global_position.y - 120.0

func exit():
	_actor.velocity = Vector2.ZERO

func physics_update(delta: float):
	var enemy = _actor

	# 重力
	if enemy.gravity_amount > 0:
		enemy.velocity.y += enemy.gravity_amount * delta
	else:
		# 浮空敌人：阻尼下落速度
		enemy.velocity.y = move_toward(enemy.velocity.y, 0, 200 * delta)

	# 没有玩家目标 → 回巡逻
	if not enemy.player_detected or not enemy.player_entity:
		_sm.transition_to("Patrol")
		return

	var target = enemy.player_entity
	var dist = enemy.global_position.distance_to(target.global_position)
	var detect = enemy.config.detection_radius if enemy.config else 200.0
	var atk = enemy.config.attack_radius if enemy.config else 40.0

	# 超出检测范围 → 回巡逻
	if dist > detect:
		_sm.transition_to("Patrol")
		return

	# 浮空敌人：悬停在玩家头顶
	if enemy.gravity_amount == 0:
		_floating_chase(enemy, target, delta, atk)
		return

	# 普通地面敌人
	_ground_chase(enemy, target, delta, atk, detect)


func _floating_chase(enemy, target: Node, delta: float, atk: float):
	var dir_x = sign(target.global_position.x - enemy.global_position.x)
	enemy.set_facing(dir_x)

	_float_target_y = target.global_position.y - 120.0

	var dx = target.global_position.x - enemy.global_position.x
	var dy = _float_target_y - enemy.global_position.y
	var speed = enemy.config.chase_speed if enemy.config else 70.0
	var float_speed = speed * 0.6

	# 碰撞探测
	var test_v = enemy.move_and_collide(Vector2(0, sign(dy) * 16), true, true, false)
	var test_h = enemy.move_and_collide(Vector2(sign(dx) * 16, 0), true, true, false)
	var blocked_v = test_v != null
	var blocked_h = test_h != null

	if blocked_v:
		enemy.velocity.x = dir_x * speed * 1.5
		enemy.velocity.y = sign(dy) * float_speed * 0.5
	elif blocked_h:
		enemy.velocity.x = 0
		enemy.velocity.y = -float_speed
	else:
		if abs(dx) > atk * 0.6:
			enemy.velocity.x = dir_x * speed
		else:
			enemy.velocity.x = move_toward(enemy.velocity.x, 0, 200 * delta)
		if abs(dy) > 10.0:
			enemy.velocity.y = sign(dy) * float_speed
		else:
			enemy.velocity.y = move_toward(enemy.velocity.y, 0, 100 * delta)

	var dist = enemy.global_position.distance_to(target.global_position)
	if dist <= atk and enemy.can_attack():
		_sm.transition_to("Attack")
		return

	if enemy.config and enemy.config.ranged and dist < atk * 0.3:
		enemy.velocity.x = -dir_x * speed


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

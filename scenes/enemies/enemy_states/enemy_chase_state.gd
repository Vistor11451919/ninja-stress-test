class_name EnemyChaseState
extends State

var _float_target_y: float = 0.0

func enter(_prev_state: String, _params: Dictionary = {}):
	_actor.velocity.x = 0
	if _actor.gravity_amount == 0 and _actor.player_entity:
		# 浮空敌人：初始目标 Y = 玩家头上 120px
		_float_target_y = _actor.player_entity.global_position.y - 120.0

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
	# 面向玩家
	var dir_x = sign(target.global_position.x - enemy.global_position.x)
	enemy.set_facing(dir_x)

	# 目标 Y = 玩家头顶 120px
	_float_target_y = target.global_position.y - 120.0

	# X 轴：保持水平距离在 attack_radius 附近
	var dx = target.global_position.x - enemy.global_position.x
	var range_padding = atk * 0.6
	var speed = enemy.config.chase_speed if enemy.config else 70.0

	# Y 轴：向目标高度移动
	var dy = _float_target_y - enemy.global_position.y
	var float_speed = speed * 0.6 if enemy.config else 40.0
	var move_vertically = abs(dy) > 10.0

	# 探测器：垂直方向是否有障碍物阻挡
	var will_collide_vertically = false
	if move_vertically:
		var test = enemy.move_and_collide(Vector2(0, sign(dy) * 8), true, true, false)
		will_collide_vertically = test != null

	if move_vertically and will_collide_vertically:
		# 垂直方向被平台挡住 → 优先水平移动绕行
		enemy.velocity.x = dir_x * speed * 1.5
		enemy.velocity.y = 0
	elif move_vertically:
		enemy.velocity.y = sign(dy) * float_speed
		if abs(dx) > range_padding:
			enemy.velocity.x = dir_x * speed
		else:
			enemy.velocity.x = move_toward(enemy.velocity.x, 0, 200 * delta)
	else:
		# Y 已到位，微调水平
		enemy.velocity.y = move_toward(enemy.velocity.y, 0, 100 * delta)
		if abs(dx) > range_padding:
			enemy.velocity.x = dir_x * speed
		else:
			enemy.velocity.x = move_toward(enemy.velocity.x, 0, 200 * delta)

	# 攻击范围内 → 攻击
	var dist = enemy.global_position.distance_to(target.global_position)
	if dist <= atk and enemy.can_attack():
		_sm.transition_to("Attack")
		return

	# 远程型太近时后退
	if enemy.config and enemy.config.ranged and dist < atk * 0.3:
		enemy.velocity.x = -dir_x * speed


func _ground_chase(enemy, target: Node, delta: float, atk: float, detect: float):
	var dir = sign(target.global_position.x - enemy.global_position.x)
	enemy.set_facing(dir)

	# 攻击范围内 → 攻击
	if enemy.global_position.distance_to(target.global_position) <= atk and enemy.can_attack():
		_sm.transition_to("Attack")
		return

	# 追击移动
	var speed = enemy.config.chase_speed if enemy.config else 100.0
	enemy.velocity.x = dir * speed

	# 远程型：保持距离（不贴脸）
	if enemy.config and enemy.config.ranged and enemy.global_position.distance_to(target.global_position) < atk * 0.5:
		enemy.velocity.x = -dir * speed

extends Node
## 自动化试玩机器人 — 无头模式下跑局收集平衡数据

signal finished(metrics: Dictionary)

var seed_value: int = 0
var god_mode: bool = false
var is_done: bool = false
var metrics: Dictionary = {}

var _elapsed: float = 0.0
var _scan_timer: float = 0.0
var _stuck_frames: int = 0
var _jump_frames: int = 0
var _attack_pulse_frames: int = 0
var _attack_wait_frames: int = 0
var _enemy_stuck_frames: int = 0
var _debug_timer: int = 0
var _nearest_enemy: EnemyBase = null
var _nearest_enemy_hp: float = -1.0
var _enemies_killed: int = 0


func _ready() -> void:
	metrics = {
		"seed": seed_value,
		"god_mode": god_mode,
		"won": false,
		"timeout": false,
		"time": 0.0,
		"floors_reached": 1,
		"final_hp": 0.0,
		"final_currency": 0,
		"enemies_killed": 0,
	}
	EventBus.enemy_died.connect(_on_enemy_died)


func _exit_tree() -> void:
	if EventBus.enemy_died.is_connected(_on_enemy_died):
		EventBus.enemy_died.disconnect(_on_enemy_died)
	Input.action_release("move_right")
	Input.action_release("jump")
	Input.action_release("attack")


func _physics_process(delta: float) -> void:
	if is_done:
		return
	_elapsed += delta
	var level := get_parent()
	var player: Node2D = level.player if level != null else null
	if player == null:
		return
	if god_mode:
		DataManager.set_attr("hp", DataManager.get_attr("max_hp", 100.0))
	_control(player)
	_track(player)
	if RogueRun.is_finished:
		_finish()
	elif _elapsed > 900.0:
		metrics["timeout"] = true
		_finish()


func _control(player: Node2D) -> void:
	_scan_timer -= 1.0
	if _scan_timer <= 0.0:
		_scan_timer = 15.0
		_nearest_enemy = _find_nearest_enemy(player)

	var moving := true
	var attacking := false
	var enemy := _nearest_enemy
	if enemy != null and is_instance_valid(enemy):
		var dist := enemy.global_position.distance_to(player.global_position)
		if dist < 160.0 and enemy.global_position.x > player.global_position.x - 30.0:
			if dist < 90.0:
				attacking = true
			if dist <= 42.0:
				moving = false
			# 敌人打不到时最多纠缠 8 秒，然后放弃继续前进
			if _nearest_enemy_hp < 0.0 or absf(_nearest_enemy_hp - enemy.hp) > 0.01:
				_nearest_enemy_hp = enemy.hp
				_enemy_stuck_frames = 0
			else:
				_enemy_stuck_frames += 1
				if _enemy_stuck_frames > 480:
					_nearest_enemy = null
					_nearest_enemy_hp = -1.0
					_enemy_stuck_frames = 0
		else:
			_nearest_enemy_hp = -1.0
			_enemy_stuck_frames = 0

	if moving:
		Input.action_press("move_right")
	else:
		Input.action_release("move_right")
	if attacking:
		if _attack_pulse_frames > 0:
			_attack_pulse_frames -= 1
			Input.action_press("attack")
		else:
			Input.action_release("attack")
			if _attack_wait_frames <= 0:
				_attack_pulse_frames = 2
				_attack_wait_frames = 10
			else:
				_attack_wait_frames -= 1
	else:
		_attack_pulse_frames = 0
		_attack_wait_frames = 0
		Input.action_release("attack")

	if _jump_frames > 0:
		_jump_frames -= 1
		Input.action_press("jump")
	else:
		Input.action_release("jump")
		if moving and player.is_on_floor() and player.velocity.x < 20.0:
			_stuck_frames += 1
			if _stuck_frames > 40:
				_jump_frames = 12
				_stuck_frames = 0
		else:
			_stuck_frames = 0


func _track(player: Node2D) -> void:
	metrics["time"] = _elapsed
	metrics["floors_reached"] = RogueRun.current_floor
	metrics["final_hp"] = DataManager.get_attr("hp")
	metrics["final_currency"] = RogueRun.currency
	metrics["enemies_killed"] = _enemies_killed


func _find_nearest_enemy(player: Node2D) -> EnemyBase:
	var level := get_parent()
	if level == null or level.floor_root == null:
		return null
	var enemies: Array[EnemyBase] = []
	_collect_enemies(level.floor_root, enemies)
	var best: EnemyBase = null
	var best_dist := INF
	for enemy in enemies:
		var dist := enemy.global_position.distance_to(player.global_position)
		if dist < best_dist and enemy.global_position.x > player.global_position.x - 30.0:
			best_dist = dist
			best = enemy
	return best


func _collect_enemies(node: Node, out: Array[EnemyBase]) -> void:
	for child in node.get_children():
		if child is EnemyBase and is_instance_valid(child):
			out.append(child)
		_collect_enemies(child, out)


func _on_enemy_died(_entity_id: int, _position: Vector2) -> void:
	_enemies_killed += 1


func _finish() -> void:
	if is_done:
		return
	is_done = true
	metrics["won"] = RogueRun.won
	metrics["time"] = _elapsed
	metrics["floors_reached"] = RogueRun.current_floor
	metrics["final_hp"] = DataManager.get_attr("hp")
	metrics["final_currency"] = RogueRun.currency
	metrics["enemies_killed"] = _enemies_killed
	Input.action_release("move_right")
	Input.action_release("jump")
	Input.action_release("attack")
	finished.emit(metrics)

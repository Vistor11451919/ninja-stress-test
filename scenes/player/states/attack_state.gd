class_name AttackState
extends State

var _locked_dir: int = 1
var _return_state: String = ""
var _fallback_timer: float = 0.0

func enter(prev_state: String, _params: Dictionary = {}):
	var player: Player = _actor
	player.velocity.x = 0
	_locked_dir = player.facing_direction
	_return_state = prev_state if prev_state in ["Idle", "Run", "Fall"] else "Fall"
	_fallback_timer = 0.3
	player._visual.add_mark("anim", 2, {"name": "attack"})
	player._hitbox.reset()
	player._hitbox.monitoring = true
	player._hitbox.get_node("HitboxShape").disabled = false
	player.attack_cooldown_timer = player.attack_cooldown

func exit():
	var player: Player = _actor
	# 信号回调（physics flush）中切状态时不能直接改 monitoring，需延迟
	player._hitbox.set_deferred("monitoring", false)
	player._hitbox.get_node("HitboxShape").set_deferred("disabled", true)

func physics_update(delta: float):
	var player: Player = _actor
	player.velocity.x = move_toward(player.velocity.x, 0, player.move_speed * 4 * delta)
	if not player._anim_playing("attack"):
		_fallback_timer -= delta
		if _fallback_timer <= 0.0:
			_sm.transition_to(_return_state)
	elif _fallback_timer < 0.3:
		_fallback_timer = 0.3
	if _fallback_timer <= 0.0:
		_sm.transition_to(_return_state)

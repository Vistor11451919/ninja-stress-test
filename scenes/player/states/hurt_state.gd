class_name HurtState
extends State

var _fallback_timer: float = 0.0


func enter(_prev_state: String, _params: Dictionary = {}):
	_actor.invulnerable = true
	_fallback_timer = 0.25
	_actor._visual.add_mark("anim", 2, {"name": "hurt"})
	var knockback = _params.get("knockback", Vector2.ZERO)
	if knockback != Vector2.ZERO:
		_actor.apply_knockback(knockback)

func physics_update(_delta: float):
	if not _actor._anim_playing("hurt"):
		_fallback_timer -= _delta
		if _fallback_timer <= 0.0:
			_sm.transition_to("Idle")
	elif _fallback_timer < 0.25:
		_fallback_timer = 0.25

func exit():
	_actor.invulnerable = false

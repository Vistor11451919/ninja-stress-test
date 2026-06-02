extends Node

## 简化版 GameManager

signal game_paused()
signal game_resumed()

var is_paused: bool = false

func _ready():
	# 注册原子效果，让忍术 timeline 能执行 spawn_projectile 等
	AtomicEffectRegistry.register_defaults()

func record_boss_defeated(_boss_name: String):
	pass

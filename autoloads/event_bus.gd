extends Node

## EventBus — 敌人 AI 测试需要的信号

signal damage_dealt(caster_id: int, target_id: int, damage: float, data: Dictionary)
signal crit_happened(caster_id: int, target_id: int)
signal story_flag_changed(flag: String, value: Variant)
signal entity_health_changed(entity_id: int, old_hp: float, new_hp: float)
signal boss_phase_changed(boss_id: int, phase_index: int)
signal item_collected(item_id: String, quantity: int)
signal inventory_changed()
signal item_used(item_id: String)
signal enemy_died(entity_id: int, global_position: Vector2)
signal boss_defeated(boss_id: int)

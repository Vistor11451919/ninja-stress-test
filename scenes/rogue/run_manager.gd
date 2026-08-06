class_name RunManager
extends Node
## 一局运行状态：种子、当前楼层（M1 最小版）

signal floor_changed(floor_number: int)

const FLOOR_SEED_STRIDE := 7919

var current_seed: int = 0
var current_floor: int = 1


func start_run(p_seed: int = -1) -> void:
	current_seed = p_seed if p_seed >= 0 else hash(Time.get_ticks_usec())
	current_floor = 1
	floor_changed.emit(current_floor)


func floor_seed() -> int:
	return current_seed + current_floor * FLOOR_SEED_STRIDE


func next_floor() -> void:
	current_floor += 1
	floor_changed.emit(current_floor)

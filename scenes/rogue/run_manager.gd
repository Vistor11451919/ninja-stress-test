class_name RunManager
extends Node
## 一局运行状态：种子、楼层、货币、事件 RNG（M3 版，注册为 autoload）

signal floor_changed(floor_number: int)
signal currency_changed(amount: int)

const FLOOR_SEED_STRIDE := 7919

var current_seed: int = 0
var current_floor: int = 1
var currency: int = 0
var rng := RandomNumberGenerator.new()


func start_run(p_seed: int = -1) -> void:
	current_seed = p_seed if p_seed >= 0 else hash(Time.get_ticks_usec())
	current_floor = 1
	currency = 0
	rng.seed = current_seed
	floor_changed.emit(current_floor)
	currency_changed.emit(currency)


func floor_seed() -> int:
	return current_seed + current_floor * FLOOR_SEED_STRIDE


func next_floor() -> void:
	current_floor += 1
	floor_changed.emit(current_floor)


func add_currency(amount: int) -> void:
	if amount <= 0:
		return
	currency += amount
	currency_changed.emit(currency)


func spend_currency(amount: int) -> bool:
	if amount <= 0 or currency < amount:
		return false
	currency -= amount
	currency_changed.emit(currency)
	return true

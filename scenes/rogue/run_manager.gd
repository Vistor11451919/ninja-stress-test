class_name RunManager
extends Node
## 一局运行状态：种子、楼层、货币、事件 RNG、胜负结算（M4 版）

signal floor_changed(floor_number: int)
signal currency_changed(amount: int)
signal run_finished(won: bool)

const FLOOR_SEED_STRIDE := 7919
const DEFAULT_MAX_FLOORS := 3

var current_seed: int = 0
var current_floor: int = 1
var max_floors: int = DEFAULT_MAX_FLOORS
var currency: int = 0
var total_currency_gained: int = 0
var kills: int = 0
var attack_buffs: int = 0
var is_finished: bool = false
var won: bool = false
var rng := RandomNumberGenerator.new()


func start_run(p_seed: int = -1) -> void:
	current_seed = p_seed if p_seed >= 0 else hash(Time.get_ticks_usec())
	current_floor = 1
	max_floors = DEFAULT_MAX_FLOORS
	currency = 0
	total_currency_gained = 0
	kills = 0
	attack_buffs = 0
	is_finished = false
	won = false
	rng.seed = current_seed
	DataManager.set_attr("attack", DataManager.get_attr("base_attack", 10.0))
	floor_changed.emit(current_floor)
	currency_changed.emit(currency)


func floor_seed() -> int:
	return current_seed + current_floor * FLOOR_SEED_STRIDE


func next_floor() -> void:
	if is_finished:
		return
	current_floor += 1
	floor_changed.emit(current_floor)


func is_last_floor() -> bool:
	return current_floor >= max_floors


func finish_run(p_won: bool) -> void:
	if is_finished:
		return
	is_finished = true
	won = p_won
	run_finished.emit(won)


func add_currency(amount: int) -> void:
	if amount <= 0:
		return
	currency += amount
	total_currency_gained += amount
	currency_changed.emit(currency)


func spend_currency(amount: int) -> bool:
	if amount <= 0 or currency < amount:
		return false
	currency -= amount
	currency_changed.emit(currency)
	return true


func add_kill() -> void:
	kills += 1


func add_attack_buff() -> void:
	attack_buffs += 1

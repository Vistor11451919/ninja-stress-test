extends SceneTree
## 试玩调度器：godot --headless -s res://scenes/rogue/playtest_runner.gd

const SEEDS: Array[int] = [111, 222, 333, 444]
const GOD_SEEDS: Array[int] = [111, 222]

var _index: int = 0
var _level: Node = null
var _bot: Node = null
var _results: Array = []


func _initialize() -> void:
	Engine.time_scale = 3.0
	_start_next()


func _process(_delta: float) -> bool:
	if _bot != null and _bot.is_done:
		_results.append(_bot.metrics)
		print("[PLAYTEST RESULT] ", JSON.stringify(_bot.metrics))
		_bot.queue_free()
		_level.queue_free()
		_bot = null
		_level = null
		if _index >= SEEDS.size():
			print("[PLAYTEST SUMMARY]")
			for result in _results:
				print("  ", JSON.stringify(result))
			print("[PLAYTEST DONE]")
			quit(0)
			return true
		_start_next()
	return false


func _start_next() -> void:
	var seed_value: int = SEEDS[_index]
	_level = load("res://scenes/rogue/rogue_test_level.tscn").instantiate()
	_level.seed_value = seed_value
	root.add_child(_level)
	_bot = load("res://scenes/rogue/playtest_bot.gd").new()
	_bot.seed_value = seed_value
	_bot.god_mode = GOD_SEEDS.has(seed_value)
	_level.add_child(_bot)
	_index += 1
	print("[PLAYTEST] run %d/%d seed=%d god=%s" % [_index, SEEDS.size(), seed_value, _bot.god_mode])

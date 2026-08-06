extends Node2D
## 肉鸽测试关卡（M3）：图生成 + 内容填充 + 掉落 + 交互点 + 调试地图

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")

@export var seed_value: int = -1
@export var start_floor: int = 1

var run: RunManager = null
var floor_root: Node2D = null
var player: Node2D = null
var info_label: Label = null
var map_viewer: DebugMapViewer = null
var _last_graph: LevelGraph = null


func _ready() -> void:
	run = RogueRun
	run.start_run(seed_value)
	if not EventBus.enemy_died.is_connected(_on_enemy_died):
		EventBus.enemy_died.connect(_on_enemy_died)
	if not RogueRun.currency_changed.is_connected(_on_currency_changed):
		RogueRun.currency_changed.connect(_on_currency_changed)
	_build_hud()
	_build_floor(start_floor)


func _build_floor(floor: int) -> void:
	if floor_root != null:
		floor_root.queue_free()
	floor_root = Node2D.new()
	floor_root.name = "FloorRoot"
	add_child(floor_root)

	var generator := FloorGenerator.new()
	var graph := generator.generate_floor(run.floor_seed(), floor)
	RoomPlacer.new().place(graph, floor_root)
	ContentPlacer.new().fill(graph, floor)

	for room in graph.get_rooms():
		var base := room.instanced_node
		if base != null and base.has_signal("exit_door_entered"):
			base.exit_door_entered.connect(_on_exit_door.bind(room))

	player = PLAYER_SCENE.instantiate()
	floor_root.add_child(player)
	var start_room := graph.get_start()
	player.global_position = start_room.position + start_room.template.start_point

	if map_viewer == null:
		map_viewer = DebugMapViewer.new()
		map_viewer.name = "DebugMap"
		add_child(map_viewer)
	map_viewer.refresh(graph)
	_last_graph = graph
	_update_hud(graph)


func _on_enemy_died(_entity_id: int, position: Vector2) -> void:
	if floor_root == null:
		return
	var pickup := ItemPickup.new()
	pickup.pickup_type = "currency"
	pickup.amount = 3 + run.current_floor * 2
	pickup.global_position = position
	floor_root.add_child(pickup)


func _on_currency_changed(_amount: int) -> void:
	if _last_graph != null:
		_update_hud(_last_graph)


func _on_exit_door(body: Node2D, room: LevelGraph.RoomNode) -> void:
	if body != player:
		return
	# M3：房间已按网格排布，物理上可直接穿过门；M4 起在这里切换房间/楼层加载
	if room.template.room_type == RoomTemplate.RoomType.BOSS:
		print("[肉鸽] 到达 Boss 房")
	else:
		print("[肉鸽] 穿过 %s 的出口" % room.template.template_name)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	info_label = Label.new()
	info_label.name = "RunInfo"
	info_label.position = Vector2(8, 8)
	info_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	info_label.add_theme_constant_override("outline_size", 3)
	info_label.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(info_label)


func _update_hud(graph: LevelGraph) -> void:
	if info_label == null:
		return
	var main_count := 0
	var branch_count := 0
	for room in graph.get_rooms():
		match room.template.room_type:
			RoomTemplate.RoomType.START, RoomTemplate.RoomType.COMBAT, RoomTemplate.RoomType.ELITE, RoomTemplate.RoomType.BOSS:
				main_count += 1
			_:
				branch_count += 1
	info_label.text = "种子:%d 楼层:%d 主线:%d 支线:%d 货币:%d | R=重建 N=下一层 M=地图 E=互动" % [
		run.current_seed,
		run.current_floor,
		main_count,
		branch_count,
		run.currency,
	]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				_build_floor(run.current_floor)
			KEY_N:
				run.next_floor()
				_build_floor(run.current_floor)
			KEY_M:
				if map_viewer != null:
					map_viewer.visible = not map_viewer.visible

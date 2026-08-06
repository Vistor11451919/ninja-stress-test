class_name Shrine
extends Area2D
## M3 交互点 — 商店 / 休息 / 事件（按 E 互动）

enum ShrineType { SHOP, REST, EVENT }

@export var shrine_type: int = ShrineType.SHOP
@export var cost: int = 25
@export var heal_amount: float = 35.0
@export var currency_reward: int = 45
@export var risk_hp_cost: float = 12.0

var player_in_range: bool = false
var _used: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 26.0
	col.shape = shape
	add_child(col)
	var vis := ColorRect.new()
	vis.size = Vector2(40, 40)
	vis.position = Vector2(-20, -20)
	vis.color = _color().darkened(0.35)
	add_child(vis)
	var icon := Sprite2D.new()
	icon.texture = PixelArt.shrine_icon(shrine_type)
	icon.scale = Vector2(1.5, 1.5)
	add_child(icon)
	var label := Label.new()
	label.text = _label_text()
	label.position = Vector2(-50, -46)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("outline_size", 2)
	add_child(label)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and player_in_range and not _used:
		trigger()


func trigger(outcome_override: int = -1) -> bool:
	if _used:
		return false
	match shrine_type:
		Shrine.ShrineType.SHOP:
			if not RogueRun.spend_currency(cost):
				return false
			InventoryManager.add_item("potion_hp", 1)
		Shrine.ShrineType.REST:
			DataManager.modify_attribute(1, "hp", heal_amount)
		Shrine.ShrineType.EVENT:
			var outcome := outcome_override
			if outcome < 0:
				outcome = 1 if RogueRun.rng.randf() < 0.5 else 0
			if outcome == 0:
				RogueRun.add_currency(currency_reward)
			else:
				DataManager.modify_attribute(1, "hp", -risk_hp_cost)
	_used = true
	queue_free()
	return true


func is_available() -> bool:
	return not _used


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player"):
		player_in_range = true


func _on_body_exited(body: Node2D) -> void:
	if body != null and body.is_in_group("player"):
		player_in_range = false


func _color() -> Color:
	match shrine_type:
		Shrine.ShrineType.SHOP:
			return Color(0.3, 0.8, 1)
		Shrine.ShrineType.REST:
			return Color(0.3, 1, 0.6)
		Shrine.ShrineType.EVENT:
			return Color(0.8, 0.6, 1)
	return Color.WHITE


func _label_text() -> String:
	match shrine_type:
		Shrine.ShrineType.SHOP:
			return "商店 %d" % cost
		Shrine.ShrineType.REST:
			return "休息 +%.0fHP" % heal_amount
		Shrine.ShrineType.EVENT:
			return "事件 ?"
	return ""

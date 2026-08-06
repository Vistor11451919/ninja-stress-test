class_name ItemPickup
extends Area2D
## M3 拾取物 — 物品（进背包）或货币（进 RunManager）

@export var pickup_type: String = "item"  # "item" / "currency"
@export var item_id: String = "potion_hp"
@export var amount: int = 1

var _collected: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	col.shape = shape
	add_child(col)
	var icon := Sprite2D.new()
	if pickup_type == "currency":
		icon.texture = load("res://assets/icons/coin_gold.png")
		icon.scale = Vector2(0.5, 0.5)
	else:
		icon.texture = PixelArt.potion_texture(Color(0.95, 0.3, 0.35))
		icon.scale = Vector2(1.2, 1.2)
	add_child(icon)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player"):
		collect()


func collect() -> void:
	if _collected:
		return
	_collected = true
	if pickup_type == "currency":
		RogueRun.add_currency(amount)
	else:
		var leftover := InventoryManager.add_item(item_id, amount)
		EventBus.item_collected.emit(item_id, amount - leftover)
	queue_free()

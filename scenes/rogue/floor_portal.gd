class_name FloorPortal
extends Area2D
## M4：Boss 击败后出现的传送门 — 触碰进入下一层/胜利

signal portal_entered(body: Node2D)

var _entered: bool = false


func _ready() -> void:
	add_to_group("floor_portals")
	collision_layer = 0
	collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 30.0
	col.shape = shape
	add_child(col)
	var vis := Sprite2D.new()
	vis.texture = PixelArt.portal_texture()
	vis.scale = Vector2(1.5, 1.5)
	add_child(vis)
	var label := Label.new()
	label.text = "传送门"
	label.position = Vector2(-36, -54)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("outline_size", 2)
	add_child(label)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	rotation += delta * 2.0


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player") and not _entered:
		_entered = true
		portal_entered.emit(body)

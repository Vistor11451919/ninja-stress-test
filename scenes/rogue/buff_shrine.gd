class_name BuffShrine
extends Area2D
## M6 强化神龛：触碰一次，本局攻击 +10%（可叠加，重开时重置）

const ATTACK_MULTIPLIER := 1.1

var _used := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	body_entered.connect(_on_body_entered)
	_build_visual()


func _build_visual() -> void:
	var bg := ColorRect.new()
	bg.size = Vector2(40, 40)
	bg.position = Vector2(-20, -46)
	bg.color = Color(1.0, 0.82, 0.25, 0.9)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var glow := ColorRect.new()
	glow.size = Vector2(28, 28)
	glow.position = Vector2(-14, -40)
	glow.color = Color(1.0, 0.95, 0.6, 0.5)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	var icon := Label.new()
	icon.text = "攻"
	icon.position = Vector2(-12, -45)
	icon.size = Vector2(24, 20)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_theme_color_override("font_color", Color(0.25, 0.12, 0.0))
	icon.add_theme_font_size_override("font_size", 18)
	add_child(icon)


func _on_body_entered(body: Node2D) -> void:
	if _used or body == null or not body is CharacterBody2D:
		return
	_used = true
	var current := DataManager.get_attr("attack", 10.0)
	DataManager.set_attr("attack", current * ATTACK_MULTIPLIER)
	RogueRun.add_attack_buff()
	_show_floating_text("攻击 +10%%")


func _show_floating_text(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.position = Vector2(-60, -80)
	label.size = Vector2(120, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("outline_size", 3)
	add_child(label)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", -120.0, 1.0)
	tween.tween_property(label, "modulate:a", 0.0, 1.0)
	tween.chain().tween_callback(label.queue_free)

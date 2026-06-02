class_name Projectile
extends Area2D

var _direction: Vector2 = Vector2.RIGHT
var _speed: float = 300.0
var _caster_id: int = -1
var _damage: float = 10.0
var _lifetime: float = 3.0
var _spawned_at: float = 0.0
var _hit_already: bool = false

@onready var _sprite: Sprite2D = $Sprite2D


func _ready():
	# 在 _ready 中连接信号，确保在物理碰撞检测之前完成
	area_entered.connect(_on_hit)
	body_entered.connect(_on_hit)
	# 没有纹理时生成占位色块（测试环境无素材）
	if _sprite and not _sprite.texture:
		var img = Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 0.8, 0.2, 1))  # 金黄色手里剑
		_sprite.texture = ImageTexture.create_from_image(img)


func launch(dir: Vector2, speed: float, caster_id: int, damage: float):
	_direction = dir
	_speed = speed
	_caster_id = caster_id
	_damage = damage
	_spawned_at = Time.get_ticks_msec() / 1000.0

	if _sprite and dir.x < 0:
		_sprite.scale.x = abs(_sprite.scale.x) * -1


	await get_tree().create_timer(_lifetime).timeout
	if is_instance_valid(self):
		_despawn()


func _physics_process(delta: float):
	position += _direction * _speed * delta


func _on_hit(_other: Node):
	if _hit_already:
		return
	_hit_already = true
	var hurtbox = _other as HurtboxComponent
	if not hurtbox or hurtbox.entity_id < 0:
		return
	if hurtbox.entity_id == _caster_id:
		return

	var final_damage = DamageUtils.resolve_damage(
		_caster_id, hurtbox.entity_id, _damage, {}, "default"
	)
	if final_damage > 0:
		var elapsed = Time.get_ticks_msec() / 1000.0 - _spawned_at
		EventBus.damage_dealt.emit(_caster_id, hurtbox.entity_id, final_damage, {})

	_despawn()


func _despawn():
	set_process(false)
	set_physics_process(false)
	queue_free()

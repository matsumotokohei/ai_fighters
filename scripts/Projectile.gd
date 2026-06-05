extends Node2D
# ============================================================
# Projectile.gd — 飛びもの（波動拳など）
# Godot 3.6互換
# ============================================================

var owner_fighter = null
var damage: int = 100
var speed: float = 400
var direction: int = 1
var hitstun: int = 20
var knockback: int = 100
var hit_connect: bool = false
var lifetime: float = 3.0

# ビジュアル
var size: float = 10.0
var color: Color = Color(1.0, 0.5, 0.2)

func _ready() -> void:
	z_index = 5
	update()

func _draw() -> void:
	# 飛びもの描画 (弾)
	draw_circle(Vector2.ZERO, size, color)
	draw_arc(Vector2.ZERO, size, 0, 2 * PI, 16, Color(1, 1, 1, 0.3), 2)
	
	# 軌跡エフェクト
	var trail_color = Color(color.r, color.g, color.b, 0.2)
	draw_circle(Vector2(-size * direction, 0), size * 0.7, trail_color)

func update_projectile(delta: float, battle_manager) -> void:
	position.x += speed * delta
	position.y += delta * 20
	lifetime -= delta
	
	# アニメーション
	rotation += delta * 5.0 * direction
	size = 8.0 + sin(OS.get_ticks_msec() * 0.01) * 2.0
	update()
	
	if lifetime <= 0:
		_impact_effect()
		queue_free()

func check_hit(target) -> bool:
	if hit_connect:
		return false
	if not is_instance_valid(target):
		return false
	
	var dist = global_position.distance_to(target.global_position)
	if dist < 40:
		var hit_data = {
			"damage": damage,
			"hitstun": hitstun,
			"knockback": knockback,
			"type": "projectile",
			"level": "special",
			"knockback_dir": direction
		}
		target.take_damage(hit_data, owner_fighter)
		hit_connect = true
		_impact_effect()
		return true
	return false

func _impact_effect() -> void:
	# ヒットエフェクト (簡易)
	var particle = ColorRect.new()
	particle.rect_size = Vector2(20, 20)
	particle.rect_position = global_position - Vector2(10, 10)
	particle.color = Color(1, 1, 1, 0.8)
	get_parent().add_child(particle)
	
	# Godot 3互換のTween
	var tween = Tween.new()
	get_parent().add_child(tween)
	tween.interpolate_property(particle, "color", Color(1, 1, 1, 0.8), Color(1, 1, 1, 0), 0.2, Tween.TRANS_LINEAR, Tween.EASE_IN_OUT)
	tween.start()
	yield(tween, "tween_completed")
	tween.queue_free()
	particle.queue_free()

extends Node2D
# ============================================================
# EffectNode.gd — 独立エフェクト描画ノード
# Effects.gd から独立Node2Dとしてスポーンされる
# 各エフェクトが独自に _draw() と _process() を持つ
# ============================================================

func _ready():
	set_process(true)

func _process(delta):
	var lifetime = get_meta("lifetime", 0.0)
	lifetime -= delta
	set_meta("lifetime", lifetime)
	if lifetime <= 0:
		queue_free()
	else:
		update()

func _draw():
	var e_type = get_meta("effect_type", 0)
	var pos = Vector2.ZERO  # ノード位置がすでにエフェクト位置
	var col = get_meta("color", Color(1, 1, 1))
	var s = get_meta("scale", 1.0)
	var lifetime = get_meta("lifetime", 0.0)
	var max_lifetime = get_meta("max_lifetime", 1.0)
	var progress = 1.0 - (lifetime / max_lifetime) if max_lifetime > 0 else 1.0
	var alpha = 1.0 - progress
	
	match e_type:
		0: _draw_hit_light(pos, col, s, progress, alpha)
		1: _draw_hit_medium(pos, col, s, progress, alpha)
		2: _draw_hit_heavy(pos, col, s, progress, alpha)
		3: _draw_hit_special(pos, col, s, progress, alpha)
		4: _draw_hit_super(pos, col, s, progress, alpha)
		5: _draw_block(pos, col, s, progress, alpha)
		6: _draw_drive_impact(pos, col, s, progress, alpha)
		7: _draw_drive_parry(pos, col, s, progress, alpha)
		8: _draw_drive_rush(pos, col, s, progress, alpha)
		9: _draw_drive_reversal(pos, col, s, progress, alpha)
		10: _draw_super_flash(pos, col, s, progress, alpha)
		11: _draw_super_aura(pos, col, s, progress, alpha)
		12: _draw_throw_impact(pos, col, s, progress, alpha)
		13: _draw_speed_line(pos, col, s, progress, alpha)
		14: _draw_ko_flash(pos, col, s, progress, alpha)
		15: _draw_wall_impact(pos, col, s, progress, alpha)
		16: _draw_dust_cloud(pos, col, s, progress, alpha)

func _draw_hit_light(pos, col, s, progress, alpha):
	var spark_count = 4
	for i in range(spark_count):
		var angle = progress * 10.0 + i * PI / 2
		var dist = 10 * s * progress
		var spark_pos = pos + Vector2(cos(angle), sin(angle)) * dist
		draw_circle(spark_pos, 3 * s * (1.0 - progress), Color(1, 1, 1, alpha))
	draw_circle(pos, 4 * s, Color(1, 1, 1, alpha * 0.8))

func _draw_hit_medium(pos, col, s, progress, alpha):
	var spark_count = 6
	for i in range(spark_count):
		var angle = progress * 8.0 + i * PI / 3
		var dist = 15 * s * progress
		var spark_pos = pos + Vector2(cos(angle), sin(angle)) * dist
		draw_circle(spark_pos, 4 * s * (1.0 - progress), Color(1, 1, 1, alpha))
	for i in range(4):
		var angle = i * PI / 2
		var ln = 12 * s * progress
		draw_line(pos, pos + Vector2(cos(angle), sin(angle)) * ln, Color(1, 1, 1, alpha * 0.6), 2 * s)
	draw_circle(pos, 5 * s, col * 1.5)

func _draw_hit_heavy(pos, col, s, progress, alpha):
	var spark_count = 8
	for i in range(spark_count):
		var angle = progress * 6.0 + i * PI / 4
		var dist = 20 * s * progress
		var spark_pos = pos + Vector2(cos(angle), sin(angle)) * dist
		draw_circle(spark_pos, 5 * s * (1.0 - progress), Color(1, 1, 1, alpha))
	var ring_radius = 25 * s * progress
	draw_arc(pos, ring_radius, 0, 2 * PI, 16, Color(1, 1, 1, alpha * 0.5), 3 * s)
	draw_circle(pos, 8 * s, Color(1, 1, 0.8, alpha * 0.7))

func _draw_hit_special(pos, col, s, progress, alpha):
	var spark_count = 12
	for i in range(spark_count):
		var angle = progress * 12.0 + i * PI / 6
		var dist = 25 * s * progress
		var spark_pos = pos + Vector2(cos(angle), sin(angle)) * dist
		draw_circle(spark_pos, 6 * s * (1.0 - progress), col)
	draw_circle(pos, 15 * s * (1.0 - progress * 0.3), col)
	var shock_radius = 30 * s * progress
	draw_arc(pos, shock_radius, 0, 2 * PI, 24, Color(1, 1, 1, alpha * 0.6), 3 * s)
	draw_arc(pos, shock_radius * 1.3, 0, 2 * PI, 24, col * 0.7, 1.5 * s)

func _draw_hit_super(pos, col, s, progress, alpha):
	var flash_radius = 40 * s * (1.0 - progress * 0.5)
	draw_circle(pos, flash_radius, Color(1, 1, 1, alpha * 0.9))
	draw_circle(pos, flash_radius * 0.6, col)
	for i in range(16):
		var angle = progress * 15.0 + i * PI / 8
		var dist = 35 * s * progress
		var spark_pos = pos + Vector2(cos(angle), sin(angle)) * dist
		draw_circle(spark_pos, 7 * s * (1.0 - progress), Color(1, 1, 0.8, alpha))
	draw_arc(pos, 50 * s * progress, 0, 2 * PI, 32, Color(1, 1, 1, alpha * 0.4), 4 * s)
	draw_arc(pos, 35 * s * progress, 0, 2 * PI, 32, col, 2 * s)

func _draw_block(pos, col, s, progress, alpha):
	var spark_count = 5
	for i in range(spark_count):
		var angle = progress * 6.0 + i * PI * 2 / spark_count
		var dist = 10 * s * progress
		var spark_pos = pos + Vector2(cos(angle), sin(angle)) * dist
		draw_circle(spark_pos, 3 * s * (1.0 - progress), Color(0.5, 0.8, 1.0, alpha))
	draw_arc(pos, 12 * s * (1.0 + progress * 0.5), 0, 2 * PI, 12, Color(0.3, 0.6, 1.0, alpha * 0.5), 2 * s)

func _draw_drive_impact(pos, col, s, progress, alpha):
	var ring_radius = 20 * s * (0.5 + progress * 1.5)
	draw_arc(pos, ring_radius, 0, 2 * PI, 20, Color(1.0, 0.2, 0.1, alpha * 0.7), 4 * s)
	draw_arc(pos, ring_radius * 0.6, 0, 2 * PI, 12, Color(1.0, 0.6, 0.2, alpha * 0.4), 2 * s)
	for i in range(6):
		var angle = i * PI / 3
		var ln = 15 * s * progress
		draw_line(pos, pos + Vector2(cos(angle), sin(angle)) * ln, Color(1, 0.8, 0.2, alpha), 3 * s)

func _draw_drive_parry(pos, col, s, progress, alpha):
	var ring_radius = 15 * s * (0.5 + progress * 2.0)
	draw_arc(pos, ring_radius, 0, 2 * PI, 24, Color(0.2, 0.5, 1.0, alpha * 0.8), 3 * s)
	draw_arc(pos, ring_radius * 0.7, 0, 2 * PI, 16, Color(0.5, 0.8, 1.0, alpha * 0.5), 1.5 * s)
	draw_circle(pos, 8 * s * (1.0 - progress * 0.3), Color(0.5, 0.8, 1.0, alpha * 0.6))

func _draw_drive_rush(pos, col, s, progress, alpha):
	var params = get_meta("params", {})
	var direction = params.get("direction", Vector2(1, 0))
	var perp = Vector2(-direction.y, direction.x)
	var line_count = 5
	for i in range(line_count):
		var offset = perp * (i - line_count/2) * 4 * s
		var line_len = 20 * s * (0.5 + progress * 0.5)
		var start_pos = pos + offset - direction * line_len * 0.5
		var end_pos = pos + offset + direction * line_len * 0.5
		draw_line(start_pos, end_pos, Color(0.3, 0.7, 1.0, alpha * 0.6), 1.5 * s)

func _draw_drive_reversal(pos, col, s, progress, alpha):
	draw_circle(pos, 18 * s * (1.0 - progress * 0.5), Color(1.0, 0.8, 0.1, alpha * 0.8))
	for i in range(8):
		var angle = i * PI / 4 + progress * 2.0
		var dist = 15 * s * progress
		var end_pos = pos + Vector2(cos(angle), sin(angle)) * dist
		draw_line(pos, end_pos, Color(1.0, 0.9, 0.3, alpha), 2 * s)

func _draw_super_flash(pos, col, s, progress, alpha):
	var flash_alpha = (1.0 - progress) * 0.6
	var flash_pos = pos
	var flash_s = s
	draw_circle(flash_pos, 100 * flash_s * (1.0 + progress * 2.0), Color(1, 1, 1, flash_alpha * 0.5))
	draw_circle(flash_pos, 60 * flash_s * (1.0 + progress), Color(1, 1, 0.8, flash_alpha * 0.7))

func _draw_super_aura(pos, col, s, progress, alpha):
	var aura_alpha = (1.0 - progress) * 0.4
	var aura_radius = 30 * s * (1.0 + progress * 0.3)
	draw_circle(pos, aura_radius, Color(col.r, col.g, col.b, aura_alpha))
	draw_arc(pos, aura_radius, 0, 2 * PI, 20, Color(col.r, col.g, col.b, aura_alpha * 0.8), 3 * s)
	draw_arc(pos, aura_radius * 0.7, 0, 2 * PI, 16, Color(1, 1, 1, aura_alpha * 0.3), 1.5 * s)

func _draw_throw_impact(pos, col, s, progress, alpha):
	var ring_radius = 10 * s + 25 * s * progress
	draw_arc(pos, ring_radius, 0, 2 * PI, 16, Color(0.8, 0.7, 0.5, alpha * 0.6), 2 * s)
	for i in range(4):
		var angle = i * PI / 2 + progress * 3.0
		var dist = 12 * s * progress
		draw_circle(pos + Vector2(cos(angle), sin(angle)) * dist, 3 * s * (1.0 - progress), Color(1, 1, 1, alpha))

func _draw_speed_line(pos, col, s, progress, alpha):
	for i in range(8):
		var angle = i * PI / 4 + 0.3
		var line_len = 15 * s + 10 * s * progress
		var start_off = Vector2(cos(angle), sin(angle)) * (5 + i % 3) * s
		draw_line(pos + start_off, pos + start_off + Vector2(cos(angle), sin(angle)) * line_len, Color(0.7, 0.7, 0.7, alpha), 1.0 * s)

func _draw_ko_flash(pos, col, s, progress, alpha):
	var flash_alpha = (1.0 - progress) * 0.7
	draw_circle(pos, 50 * (1.0 + progress * 2.0), Color(1, 1, 1, flash_alpha))
	draw_circle(pos, 30 * (1.0 + progress), Color(1, 0.9, 0.5, flash_alpha * 0.8))

func _draw_wall_impact(pos, col, s, progress, alpha):
	var params = get_meta("params", {})
	var wall_normal = params.get("normal", Vector2(-1, 0))
	for i in range(6):
		var angle = wall_normal.angle() + (i - 3) * 0.3
		var dist = 20 * s * progress
		var start_pos = pos + wall_normal * 5 * s
		var end_pos = pos + Vector2(cos(angle), sin(angle)) * dist
		draw_line(start_pos, end_pos, Color(1, 1, 1, alpha * 0.7), 2 * s)
	var ring_radius = 15 * s * progress
	draw_arc(pos, ring_radius, 0, PI, 8, Color(1, 0.5, 0.2, alpha * 0.5), 2 * s)

func _draw_dust_cloud(pos, col, s, progress, alpha):
	for i in range(5):
		var offset_x = (i - 2) * 8 * s * (0.5 + progress * 0.5)
		var offset_y = -5 * s * progress
		var cloud_size = 4 * s * progress
		draw_circle(pos + Vector2(offset_x, offset_y), cloud_size, Color(0.6, 0.55, 0.5, alpha * 0.4))

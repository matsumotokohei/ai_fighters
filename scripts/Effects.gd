extends Node2D
# ============================================================
# Effects.gd — エフェクト管理システム
# ヒットエフェクト、ガードエフェクト、ドライブシステム演出、
# スーパーアート演出などを管理する (Godot 3.6互換)
# ============================================================

enum {
	HIT_LIGHT,      # 0: 弱攻撃ヒット
	HIT_MEDIUM,     # 1: 中攻撃ヒット
	HIT_HEAVY,      # 2: 強攻撃ヒット
	HIT_SPECIAL,    # 3: 必殺技ヒット
	HIT_SUPER,      # 4: スーパーアートヒット
	BLOCK,          # 5: ガード
	DRIVE_IMPACT,   # 6: ドライブインパクト
	DRIVE_PARRY,    # 7: ドライブパーリー
	DRIVE_RUSH,     # 8: ドライブラッシュ
	DRIVE_REVERSAL, # 9: ドライブリバーサル
	SUPER_FLASH,    # 10: スーパー発動フラッシュ
	SUPER_AURA,     # 11: スーパーオーラ
	THROW_IMPACT,   # 12: 投げ衝撃波
	SPEED_LINE,     # 13: スピード線
	KO_FLASH,       # 14: KOフラッシュ
	WALL_IMPACT,    # 15: 壁衝突
	DUST_CLOUD      # 16: 着地ダスト
}

var active_effects = []

func _ready():
	z_index = 100
	set_process(true)

# メインエフェクト生成関数
func spawn_effect(e_type, pos, col = Color(1, 1, 1), s = 1.0, extra_params = {}):
	var max_life = 0.2
	match e_type:
		HIT_LIGHT:      max_life = 0.15
		HIT_MEDIUM:     max_life = 0.25
		HIT_HEAVY:      max_life = 0.4
		HIT_SPECIAL:    max_life = 0.5
		HIT_SUPER:      max_life = 0.8
		BLOCK:          max_life = 0.2
		DRIVE_IMPACT:   max_life = 0.6
		DRIVE_PARRY:    max_life = 0.4
		DRIVE_RUSH:     max_life = 0.3
		DRIVE_REVERSAL: max_life = 0.5
		SUPER_FLASH:    max_life = 0.15
		SUPER_AURA:     max_life = 0.8
		THROW_IMPACT:   max_life = 0.3
		SPEED_LINE:     max_life = 0.2
		KO_FLASH:       max_life = 0.5
		WALL_IMPACT:    max_life = 0.5
		DUST_CLOUD:     max_life = 0.3
	
	var e = {
		"type": e_type,
		"position": pos,
		"color": col,
		"scale": s,
		"lifetime": max_life,
		"max_lifetime": max_life,
		"frame": 0.0,
		"params": extra_params
	}
	active_effects.append(e)

# ---- 進捗ヘルパー ----
func _progress(e):
	return 1.0 - (e["lifetime"] / e["max_lifetime"])

func _alpha(e):
	return 1.0 - _progress(e)

# ---- ヒットエフェクト描画 ----
func _draw_hit_effect(e):
	var progress = _progress(e)
	var alpha = _alpha(e)
	var pos = e["position"]
	var s = e["scale"]
	var col = e["color"]
	
	match e["type"]:
		HIT_LIGHT:
			var spark_count = 4
			for i in range(spark_count):
				var angle = progress * 10.0 + i * PI / 2
				var dist = 10 * s * progress
				var spark_pos = pos + Vector2(cos(angle), sin(angle)) * dist
				draw_circle(spark_pos, 3 * s * (1.0 - progress), Color(1, 1, 1, alpha))
			draw_circle(pos, 4 * s, Color(1, 1, 1, alpha * 0.8))
			
		HIT_MEDIUM:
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
			
		HIT_HEAVY:
			var spark_count = 8
			for i in range(spark_count):
				var angle = progress * 6.0 + i * PI / 4
				var dist = 20 * s * progress
				var spark_pos = pos + Vector2(cos(angle), sin(angle)) * dist
				draw_circle(spark_pos, 5 * s * (1.0 - progress), Color(1, 1, 1, alpha))
			var ring_radius = 25 * s * progress
			var ring_color = Color(1, 1, 1, alpha * 0.5)
			draw_arc(pos, ring_radius, 0, 2 * PI, 16, ring_color, 3 * s)
			draw_circle(pos, 8 * s, Color(1, 1, 0.8, alpha * 0.7))
			
		HIT_SPECIAL:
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
			
		HIT_SUPER:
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

# ---- ガードエフェクト ----
func _draw_block_effect(e):
	var progress = _progress(e)
	var alpha = _alpha(e)
	var pos = e["position"]
	var s = e["scale"]
	var spark_count = 5
	for i in range(spark_count):
		var angle = progress * 6.0 + i * PI * 2 / spark_count
		var dist = 10 * s * progress
		var spark_pos = pos + Vector2(cos(angle), sin(angle)) * dist
		draw_circle(spark_pos, 3 * s * (1.0 - progress), Color(0.5, 0.8, 1.0, alpha))
	draw_arc(pos, 12 * s * (1.0 + progress * 0.5), 0, 2 * PI, 12, Color(0.3, 0.6, 1.0, alpha * 0.5), 2 * s)

# ---- ドライブインパクト ----
func _draw_drive_impact_effect(e):
	var progress = _progress(e)
	var alpha = _alpha(e)
	var pos = e["position"]
	var s = e["scale"]
	var ring_radius = 20 * s * (0.5 + progress * 1.5)
	draw_arc(pos, ring_radius, 0, 2 * PI, 20, Color(1.0, 0.2, 0.1, alpha * 0.7), 4 * s)
	draw_arc(pos, ring_radius * 0.6, 0, 2 * PI, 12, Color(1.0, 0.6, 0.2, alpha * 0.4), 2 * s)
	for i in range(6):
		var angle = i * PI / 3
		var ln = 15 * s * progress
		draw_line(pos, pos + Vector2(cos(angle), sin(angle)) * ln, Color(1, 0.8, 0.2, alpha), 3 * s)

# ---- ドライブパーリー ----
func _draw_drive_parry_effect(e):
	var progress = _progress(e)
	var alpha = _alpha(e)
	var pos = e["position"]
	var s = e["scale"]
	var ring_radius = 15 * s * (0.5 + progress * 2.0)
	draw_arc(pos, ring_radius, 0, 2 * PI, 24, Color(0.2, 0.5, 1.0, alpha * 0.8), 3 * s)
	draw_arc(pos, ring_radius * 0.7, 0, 2 * PI, 16, Color(0.5, 0.8, 1.0, alpha * 0.5), 1.5 * s)
	draw_circle(pos, 8 * s * (1.0 - progress * 0.3), Color(0.5, 0.8, 1.0, alpha * 0.6))

# ---- ドライブラッシュ ----
func _draw_drive_rush_effect(e):
	var progress = _progress(e)
	var alpha = _alpha(e)
	var pos = e["position"]
	var s = e["scale"]
	var direction = e["params"].get("direction", Vector2(1, 0))
	var perp = Vector2(-direction.y, direction.x)
	var line_count = 5
	for i in range(line_count):
		var offset = perp * (i - line_count/2) * 4 * s
		var line_len = 20 * s * (0.5 + progress * 0.5)
		var start_pos = pos + offset - direction * line_len * 0.5
		var end_pos = pos + offset + direction * line_len * 0.5
		draw_line(start_pos, end_pos, Color(0.3, 0.7, 1.0, alpha * 0.6), 1.5 * s)

# ---- ドライブリバーサル ----
func _draw_drive_reversal_effect(e):
	var progress = _progress(e)
	var alpha = _alpha(e)
	var pos = e["position"]
	var s = e["scale"]
	draw_circle(pos, 18 * s * (1.0 - progress * 0.5), Color(1.0, 0.8, 0.1, alpha * 0.8))
	for i in range(8):
		var angle = i * PI / 4 + progress * 2.0
		var dist = 15 * s * progress
		var end_pos = pos + Vector2(cos(angle), sin(angle)) * dist
		draw_line(pos, end_pos, Color(1.0, 0.9, 0.3, alpha), 2 * s)

# ---- スーパーフラッシュ ----
func _draw_super_flash_effect(e):
	var progress = _progress(e)
	var alpha = (1.0 - progress) * 0.6
	var pos = e["position"]
	var s = e["scale"]
	draw_circle(pos, 100 * s * (1.0 + progress * 2.0), Color(1, 1, 1, alpha * 0.5))
	draw_circle(pos, 60 * s * (1.0 + progress), Color(1, 1, 0.8, alpha * 0.7))

# ---- スーパーオーラ ----
func _draw_super_aura_effect(e):
	var progress = _progress(e)
	var alpha = (1.0 - progress) * 0.4
	var pos = e["position"]
	var s = e["scale"]
	var col = e["color"]
	var aura_radius = 30 * s * (1.0 + progress * 0.3)
	draw_circle(pos, aura_radius, Color(col.r, col.g, col.b, alpha))
	draw_arc(pos, aura_radius, 0, 2 * PI, 20, Color(col.r, col.g, col.b, alpha * 0.8), 3 * s)
	draw_arc(pos, aura_radius * 0.7, 0, 2 * PI, 16, Color(1, 1, 1, alpha * 0.3), 1.5 * s)

# ---- 投げ衝撃波 ----
func _draw_throw_impact_effect(e):
	var progress = _progress(e)
	var alpha = _alpha(e)
	var pos = e["position"]
	var s = e["scale"]
	var ring_radius = 10 * s + 25 * s * progress
	draw_arc(pos, ring_radius, 0, 2 * PI, 16, Color(0.8, 0.7, 0.5, alpha * 0.6), 2 * s)
	for i in range(4):
		var angle = i * PI / 2 + progress * 3.0
		var dist = 12 * s * progress
		draw_circle(pos + Vector2(cos(angle), sin(angle)) * dist, 3 * s * (1.0 - progress), Color(1, 1, 1, alpha))

# ---- スピード線 ----
func _draw_speed_line_effect(e):
	var progress = _progress(e)
	var alpha = _alpha(e)
	var pos = e["position"]
	var s = e["scale"]
	for i in range(8):
		var angle = i * PI / 4 + 0.3
		var line_len = 15 * s + 10 * s * progress
		var start_off = Vector2(cos(angle), sin(angle)) * (5 + i % 3) * s
		draw_line(pos + start_off, pos + start_off + Vector2(cos(angle), sin(angle)) * line_len, Color(0.7, 0.7, 0.7, alpha), 1.0 * s)

# ---- KOフラッシュ ----
func _draw_ko_flash_effect(e):
	var progress = _progress(e)
	var alpha = (1.0 - progress) * 0.7
	var pos = e["position"]
	draw_circle(pos, 50 * (1.0 + progress * 2.0), Color(1, 1, 1, alpha))
	draw_circle(pos, 30 * (1.0 + progress), Color(1, 0.9, 0.5, alpha * 0.8))

# ---- 壁衝突 ----
func _draw_wall_impact_effect(e):
	var progress = _progress(e)
	var alpha = _alpha(e)
	var pos = e["position"]
	var s = e["scale"]
	var wall_normal = e["params"].get("normal", Vector2(-1, 0))
	for i in range(6):
		var angle = wall_normal.angle() + (i - 3) * 0.3
		var dist = 20 * s * progress
		var start_pos = pos + wall_normal * 5 * s
		var end_pos = pos + Vector2(cos(angle), sin(angle)) * dist
		draw_line(start_pos, end_pos, Color(1, 1, 1, alpha * 0.7), 2 * s)
	var ring_radius = 15 * s * progress
	draw_arc(pos, ring_radius, 0, PI, 8, Color(1, 0.5, 0.2, alpha * 0.5), 2 * s)

# ---- 着地ダスト ----
func _draw_dust_cloud_effect(e):
	var progress = _progress(e)
	var alpha = _alpha(e)
	var pos = e["position"]
	var s = e["scale"]
	for i in range(5):
		var offset_x = (i - 2) * 8 * s * (0.5 + progress * 0.5)
		var offset_y = -5 * s * progress
		var cloud_size = 4 * s * progress
		draw_circle(pos + Vector2(offset_x, offset_y), cloud_size, Color(0.6, 0.55, 0.5, alpha * 0.4))

# ---- 独立Node2Dエフェクトスポーン ----
func spawn_independent_effect(e_type, pos, col = Color(1, 1, 1), s = 1.0, extra_params = {}):
	# 各エフェクトを独立したNode2Dとして生成
	# これにより複数エフェクトの重なりが正しく描画される
	var node = Node2D.new()
	node.position = pos
	node.z_index = 100 + active_effects.size()
	
	# エフェクトデータをノードに直接保存
	node.set_meta("effect_type", e_type)
	node.set_meta("color", col)
	node.set_meta("scale", s)
	node.set_meta("params", extra_params)
	
	var max_life = _get_effect_lifetime(e_type)
	node.set_meta("lifetime", max_life)
	node.set_meta("max_lifetime", max_life)
	
	# _draw と _process を動的に追加
	node.set_script(load("res://scripts/EffectNode.gd"))
	
	# 既存のエフェクトリストにも追加（後方互換性のため）
	var e = {
		"type": e_type,
		"position": pos,
		"color": col,
		"scale": s,
		"lifetime": max_life,
		"max_lifetime": max_life,
		"frame": 0.0,
		"params": extra_params
	}
	active_effects.append(e)
	
	add_child(node)
	return node

func _get_effect_lifetime(e_type: int) -> float:
	match e_type:
		HIT_LIGHT:      return 0.15
		HIT_MEDIUM:     return 0.25
		HIT_HEAVY:      return 0.4
		HIT_SPECIAL:    return 0.5
		HIT_SUPER:      return 0.8
		BLOCK:          return 0.2
		DRIVE_IMPACT:   return 0.6
		DRIVE_PARRY:    return 0.4
		DRIVE_RUSH:     return 0.3
		DRIVE_REVERSAL: return 0.5
		SUPER_FLASH:    return 0.15
		SUPER_AURA:     return 0.8
		THROW_IMPACT:   return 0.3
		SPEED_LINE:     return 0.2
		KO_FLASH:       return 0.5
		WALL_IMPACT:    return 0.5
		DUST_CLOUD:     return 0.3
		_: return 0.2

# ---- _process: エフェクト更新 ----
func _process(delta):
	var i = 0
	while i < active_effects.size():
		var e = active_effects[i]
		e["lifetime"] -= delta
		e["frame"] = 1.0 - (e["lifetime"] / e["max_lifetime"])
		if e["lifetime"] <= 0:
			active_effects.remove(i)
		else:
			i += 1
	update()

# ---- _draw: 全エフェクト描画 ----
func _draw():
	for e in active_effects:
		match e["type"]:
			HIT_LIGHT, HIT_MEDIUM, HIT_HEAVY, HIT_SPECIAL, HIT_SUPER:
				_draw_hit_effect(e)
			BLOCK:
				_draw_block_effect(e)
			DRIVE_IMPACT:
				_draw_drive_impact_effect(e)
			DRIVE_PARRY:
				_draw_drive_parry_effect(e)
			DRIVE_RUSH:
				_draw_drive_rush_effect(e)
			DRIVE_REVERSAL:
				_draw_drive_reversal_effect(e)
			SUPER_FLASH:
				_draw_super_flash_effect(e)
			SUPER_AURA:
				_draw_super_aura_effect(e)
			THROW_IMPACT:
				_draw_throw_impact_effect(e)
			SPEED_LINE:
				_draw_speed_line_effect(e)
			KO_FLASH:
				_draw_ko_flash_effect(e)
			WALL_IMPACT:
				_draw_wall_impact_effect(e)
			DUST_CLOUD:
				_draw_dust_cloud_effect(e)

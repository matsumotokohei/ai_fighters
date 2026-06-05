extends Control
# ============================================================
# CharacterPreview.gd — キャラクター選択画面の棒人間プレビュー
# 選択中のキャラを簡易描画する
# player_index で P1(0)/P2(1) を区別
# ============================================================

var char_index: int = -1 setget set_char_index
var player_index: int = 0

func set_char_index(idx: int) -> void:
	char_index = idx
	update()

func _draw() -> void:
	if char_index < 0:
		return
	
	var cd = CharacterData
	if not cd or char_index >= cd.get_character_count():
		return
	
	var data = cd.get_character(char_index)
	var props = data.get("body_props", {})
	var colors = data.get("colors", {})
	
	var body_color = colors.get("body", Color(1, 1, 1))
	var head_color = colors.get("head", Color(1.0, 0.8, 0.6))
	var limb_color = colors.get("limb", Color(1, 1, 1))
	var accent_color = colors.get("accent", Color(1, 1, 1))
	var hair_color = colors.get("hair", Color(0, 0, 0))
	
	# プロポーション（プレビュー用に少し縮小）
	var scale_factor = 3.5
	var head_size = props.get("head_size", 12) * scale_factor * 0.5
	var torso_len = props.get("torso_len", 30) * scale_factor * 0.5
	var arm_len = props.get("arm_len", 24) * scale_factor * 0.5
	var leg_len = props.get("leg_len", 28) * scale_factor * 0.5
	var thickness = props.get("thickness", 3) * scale_factor * 0.7
	var shoulder_w = props.get("shoulder_width", 14) * scale_factor * 0.5
	
	# プレビューエリアの中央に描画
	var cx = rect_size.x / 2
	var cy = rect_size.y / 2 + 20  # 少し下に
	
	# 頭の位置
	var head_y = cy - torso_len * 0.5 - head_size - 5
	var neck_y = cy - torso_len * 0.5
	
	# ---- 胴体 ----
	draw_line(
		Vector2(cx, neck_y),
		Vector2(cx, neck_y + torso_len),
		body_color, max(thickness, 2)
	)
	
	# ---- 頭 ----
	var head_center = Vector2(cx, head_y)
	draw_circle(head_center, head_size, head_color)
	# 輪郭（draw_arcで代用）
	draw_arc(head_center, head_size, 0, 2 * PI, 16, Color(0, 0, 0), 1.5)
	
	# ---- 髪（簡易） ----
	var hair_style = char_index % 5
	match hair_style:
		0: # 短髪
			draw_arc(head_center + Vector2(0, -head_size * 0.3), head_size * 1.1, -PI, 0, 8, hair_color, 2)
		1: # 長髪（後ろ）
			draw_line(head_center + Vector2(-head_size * 0.1, -head_size * 0.5), head_center + Vector2(-head_size * 0.3, head_size * 0.8), hair_color, 2)
			draw_line(head_center + Vector2(head_size * 0.1, -head_size * 0.5), head_center + Vector2(head_size * 0.3, head_size * 0.8), hair_color, 2)
		2: # モヒカン
			draw_line(head_center + Vector2(0, -head_size * 1.2), head_center + Vector2(0, -head_size * 0.2), hair_color, 3)
		3: # アホ毛
			draw_line(head_center + Vector2(0, -head_size * 0.8), head_center + Vector2(3, -head_size * 1.4), hair_color, 2)
		4: # 坊主
			draw_arc(head_center + Vector2(0, -head_size * 0.2), head_size * 0.9, PI, 0, 8, hair_color, 2)
	
	# ---- 腕（基本ポーズ：やや広げた状態） ----
	var shoulder_y = neck_y
	var shoulder_lx = cx - shoulder_w * 0.5
	var shoulder_rx = cx + shoulder_w * 0.5
	
	# 左腕
	var elbow_lx = shoulder_lx - arm_len * 0.3
	var elbow_ly = shoulder_y + arm_len * 0.3
	var hand_lx = elbow_lx - arm_len * 0.4
	var hand_ly = elbow_ly + arm_len * 0.4
	
	draw_line(
		Vector2(shoulder_lx, shoulder_y),
		Vector2(elbow_lx, elbow_ly),
		limb_color, max(thickness * 0.8, 1.5)
	)
	draw_line(
		Vector2(elbow_lx, elbow_ly),
		Vector2(hand_lx, hand_ly),
		limb_color, max(thickness * 0.8, 1.5)
	)
	
	# 右腕
	var elbow_rx = shoulder_rx + arm_len * 0.3
	var elbow_ry = shoulder_y + arm_len * 0.3
	var hand_rx = elbow_rx + arm_len * 0.3
	var hand_ry = elbow_ry + arm_len * 0.3
	
	draw_line(
		Vector2(shoulder_rx, shoulder_y),
		Vector2(elbow_rx, elbow_ry),
		limb_color, max(thickness * 0.8, 1.5)
	)
	draw_line(
		Vector2(elbow_rx, elbow_ry),
		Vector2(hand_rx, hand_ry),
		limb_color, max(thickness * 0.8, 1.5)
	)
	
	# ---- 脚 ----
	var hip_y = neck_y + torso_len
	var hip_lx = cx - 4 * scale_factor * 0.5
	var hip_rx = cx + 4 * scale_factor * 0.5
	
	# 左脚
	var knee_lx = hip_lx - leg_len * 0.2
	var knee_ly = hip_y + leg_len * 0.5
	var foot_lx = knee_lx - leg_len * 0.2
	var foot_ly = knee_ly + leg_len * 0.5
	
	draw_line(
		Vector2(hip_lx, hip_y),
		Vector2(knee_lx, knee_ly),
		limb_color, max(thickness * 0.9, 1.5)
	)
	draw_line(
		Vector2(knee_lx, knee_ly),
		Vector2(foot_lx, foot_ly),
		limb_color, max(thickness * 0.9, 1.5)
	)
	
	# 右脚
	var knee_rx = hip_rx + leg_len * 0.2
	var knee_ry = hip_y + leg_len * 0.5
	var foot_rx = knee_rx + leg_len * 0.2
	var foot_ry = knee_ry + leg_len * 0.5
	
	draw_line(
		Vector2(hip_rx, hip_y),
		Vector2(knee_rx, knee_ry),
		limb_color, max(thickness * 0.9, 1.5)
	)
	draw_line(
		Vector2(knee_rx, knee_ry),
		Vector2(foot_rx, foot_ry),
		limb_color, max(thickness * 0.9, 1.5)
	)
	
	# ---- アクセサリ ----
	match char_index:
		0: # Kenjin: 鉢巻
			draw_line(head_center + Vector2(-head_size * 0.9, -head_size * 0.2), head_center + Vector2(head_size * 0.9, -head_size * 0.2), Color(1, 1, 1), 2)
		1: # Mizuki: リボン
			draw_line(head_center + Vector2(0, -head_size * 0.8), head_center + Vector2(head_size * 0.5, -head_size * 0.3), Color(1, 0.5, 0.8), 2)
		2: # Gorilla: ベルト
			draw_line(Vector2(cx - shoulder_w * 0.4, hip_y - 2), Vector2(cx + shoulder_w * 0.4, hip_y - 2), Color(0.8, 0.4, 0), 3)
		3: # Shadow: マフラー
			draw_line(Vector2(neck_y + 2, shoulder_y + 2), Vector2(cx, shoulder_y + 8), Color(0.5, 0, 0.5), 2)
		4: # Blaze: 炎オーラ
			draw_circle(head_center, head_size * 1.4, Color(1, 0.5, 0, 0.2))
	# 残りのアクセサリは色とプロポーションで差別化
	
	# ---- ステータスバー（簡易体力） ----
	var stats = data.get("stats", {})
	var hp = stats.get("hp", 1000) / 1000.0
	var bar_w = rect_size.x * 0.7
	var bar_h = 6
	var bar_x = (rect_size.x - bar_w) / 2
	var bar_y = rect_size.y - 20
	
	# 背景
	draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color(0.2, 0.2, 0.2, 0.5))
	# HP
	var hp_color: Color
	if hp > 0.5:
		hp_color = Color(0.2, 1.0, 0.2)
	elif hp > 0.25:
		hp_color = Color(1.0, 0.8, 0.0)
	else:
		hp_color = Color(1.0, 0.2, 0.2)
	draw_rect(Rect2(bar_x, bar_y, bar_w * hp, bar_h), hp_color)

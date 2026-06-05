extends Control
# ============================================================
# CharacterASCIIPreview.gd — 棒人間プレビュー（図形描画版）
# draw_string ではなく draw_line / draw_circle / draw_rect で描画
# ============================================================

var char_index: int = -1 setget set_char_index
var player_index: int = 0

func _ready() -> void:
	pass

func set_char_index(idx: int) -> void:
	if char_index == idx:
		return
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

	var body_color: Color = colors.get("body", Color(1, 1, 1))
	var head_color: Color = colors.get("head", Color(1.0, 0.8, 0.6))
	var limb_color: Color = colors.get("limb", Color(1, 1, 1))
	var accent_color: Color = colors.get("accent", Color(1, 1, 1))
	var hair_color: Color = colors.get("hair", Color(0, 0, 0))

	var cx = rect_size.x / 2
	var cy = rect_size.y / 2 + 10

	# プロポーションデータ（拡大率 1.5 で見やすく）
	var scale = 1.5
	var hs = props.get("head_size", 12) * scale
	var tl = props.get("torso_len", 30) * scale
	var al = props.get("arm_len", 24) * scale
	var ll = props.get("leg_len", 28) * scale
	var sw = props.get("shoulder_width", 14) * scale

	var hx = cx
	var hy = cy - tl - hs
	var shx_l = cx - sw * 0.45
	var shx_r = cx + sw * 0.45
	var shy = cy - tl

	# 頭（円）
	draw_circle(Vector2(hx, hy), hs * 0.6, head_color)

	# 胴体（線）
	draw_line(Vector2(cx, shy), Vector2(cx, cy), body_color, 3)

	# 左腕
	var el = Vector2(shx_l - al * 0.3, shy + al * 0.3)
	var hl = Vector2(el.x - al * 0.25, el.y + al * 0.3)
	draw_line(Vector2(shx_l, shy), el, limb_color, 2.5)
	draw_line(el, hl, limb_color, 2.5)

	# 右腕
	var er = Vector2(shx_r + al * 0.3, shy + al * 0.3)
	var hr = Vector2(er.x + al * 0.25, er.y + al * 0.3)
	draw_line(Vector2(shx_r, shy), er, limb_color, 2.5)
	draw_line(er, hr, limb_color, 2.5)

	# 左脚
	var kl = Vector2(cx - sw * 0.2, cy + ll * 0.5)
	var fl = Vector2(kl.x - ll * 0.2, kl.y + ll * 0.45)
	draw_line(Vector2(cx - sw * 0.15, cy), kl, limb_color, 2.5)
	draw_line(kl, fl, limb_color, 2.5)

	# 右脚
	var kr = Vector2(cx + sw * 0.2, cy + ll * 0.5)
	var fr = Vector2(kr.x + ll * 0.2, kr.y + ll * 0.45)
	draw_line(Vector2(cx + sw * 0.15, cy), kr, limb_color, 2.5)
	draw_line(kr, fr, limb_color, 2.5)

	# 手（小さな円）
	draw_circle(hl, 3.5, limb_color)
	draw_circle(hr, 3.5, limb_color)
	draw_circle(fl, 3.5, limb_color)
	draw_circle(fr, 3.5, limb_color)

	# ---- HP バー ----
	var stats = data.get("stats", {})
	var hp = stats.get("hp", 1000) / 1000.0
	var bw = rect_size.x * 0.7
	var bx = (rect_size.x - bw) / 2
	var by = rect_size.y - 20

	draw_rect(Rect2(bx, by, bw, 8), Color(0.2, 0.2, 0.2, 0.6))
	var hc: Color
	if hp > 0.5:
		hc = Color(0.2, 1.0, 0.2)
	elif hp > 0.25:
		hc = Color(1.0, 0.8, 0.0)
	else:
		hc = Color(1.0, 0.2, 0.2)
	draw_rect(Rect2(bx, by, bw * hp, 8), hc)

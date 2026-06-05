extends Node2D
# ============================================================
# BattleBackground.gd — 戦闘画面の背景描画（改善版）
# Node2D で _draw() を使って背景を描画する
# ステージパターン: 0=標準, 1=黄昏, 2=夜
# 地面ライン: y≈672（1920x1080画面、上から62%, 下から408px）
# ============================================================

var stage_pattern: int = 0 setget set_stage_pattern

# 画面サイズ（1920x1080基準、カメラズーム考慮）
var _screen_w: float = 1920.0
var _screen_h: float = 1080.0

func _ready() -> void:
	VisualServer.set_default_clear_color(Color(0.05, 0.05, 0.08, 1.0))

func set_stage_pattern(pattern: int) -> void:
	stage_pattern = pattern
	update()

func _draw() -> void:
	var w = _screen_w
	var h = _screen_h
	var center_x = 0
	var ground_y = 672  # 地面ライン（画面下から408px）
	
	match stage_pattern:
		0: _draw_standard(w, h, center_x, ground_y)
		1: _draw_sunset(w, h, center_x, ground_y)
		2: _draw_night(w, h, center_x, ground_y)
		_: _draw_standard(w, h, center_x, ground_y)
	
	# デバッグモード時のみキャリブレーションマーカー表示
	if Global.debug_mode:
		_calibration_markers()

# ---- キャリブレーションマーカー（デバッグ用） ----
func _calibration_markers() -> void:
	# Cyan dot at world (0,0)
	draw_circle(Vector2(0, 0), 8, Color(0, 1, 1))
	draw_circle(Vector2(0, 0), 2, Color(0, 0, 0))
	# Yellow dot at P1 start position
	draw_circle(Vector2(-250, -50), 8, Color(1, 1, 0))
	draw_circle(Vector2(-250, -50), 2, Color(0, 0, 0))
	# Magenta dot at P2 start position
	draw_circle(Vector2(250, -45), 8, Color(1, 0, 1))
	draw_circle(Vector2(250, -45), 2, Color(0, 0, 0))

# ---- 地面描画ヘルパー ----
func _draw_ground(w: float, h: float, center_x: float, ground_y: float,
	sky_top: Color, sky_bot: Color,
	ground_color: Color, ground_detail: Color) -> void:
	
	# 空（グラデーションは線の集まりで表現）
	var sky_steps = 20
	var step_h = ground_y / sky_steps
	for i in range(sky_steps):
		var t = float(i) / sky_steps
		var col = sky_top.linear_interpolate(sky_bot, t)
		var y1 = i * step_h
		var y2 = (i + 1) * step_h
		var top = y1 - h/2
		var bot = y2 - h/2
		draw_rect(Rect2(center_x - w/2, top, w, bot - top), col)
	
	# 地面
	var ground_top = ground_y - h/2
	var ground_bot = h/2
	draw_rect(Rect2(center_x - w/2, ground_top, w, ground_bot - ground_top), ground_color)
	
	# 地面ライン（太めの線）
	draw_line(
		Vector2(center_x - w/2, ground_top),
		Vector2(center_x + w/2, ground_top),
		ground_detail, 4.0
	)
	
	# 地面のテクスチャ（簡易的な横線）
	for i in range(5):
		var yy = ground_top + 30 + i * 40
		if yy < ground_bot:
			var alpha = 0.1 + i * 0.03
			draw_line(
				Vector2(center_x - w/2, yy),
				Vector2(center_x + w/2, yy),
				Color(1, 1, 1, alpha), 1.0
			)

# ---- 標準ステージ（日中） ----
func _draw_standard(w: float, h: float, center_x: float, ground_y: float) -> void:
	_draw_ground(w, h, center_x, ground_y,
		Color(0.3, 0.5, 0.8),     # 空の上部（青）
		Color(0.6, 0.7, 0.9),     # 空の下部（薄青）
		Color(0.25, 0.22, 0.2),   # 地面
		Color(0.4, 0.35, 0.3)     # 地面ライン
	)

# ---- 黄昏ステージ ----
func _draw_sunset(w: float, h: float, center_x: float, ground_y: float) -> void:
	_draw_ground(w, h, center_x, ground_y,
		Color(0.5, 0.2, 0.3),     # 空の上部（紫）
		Color(0.9, 0.5, 0.3),     # 空の下部（オレンジ）
		Color(0.2, 0.18, 0.15),   # 地面
		Color(0.5, 0.3, 0.2)      # 地面ライン
	)

# ---- 夜ステージ ----
func _draw_night(w: float, h: float, center_x: float, ground_y: float) -> void:
	_draw_ground(w, h, center_x, ground_y,
		Color(0.02, 0.02, 0.08),  # 空の上部（濃紺）
		Color(0.08, 0.05, 0.15),  # 空の下部（暗紫）
		Color(0.12, 0.1, 0.08),   # 地面
		Color(0.2, 0.15, 0.1)     # 地面ライン
	)
	
	# 星を追加
	var rng = RandomNumberGenerator.new()
	rng.seed = hash("stars")
	var center = center_x
	var hw = w * 0.4
	var sky_top = -h/2 + 20
	var sky_bot = ground_y - h/2 - 20
	for i in range(60):
		var sx = center + rng.randf_range(-hw, hw)
		var sy = sky_top + rng.randf() * (sky_bot - sky_top)
		var brightness = 0.3 + rng.randf() * 0.7
		var size = 1.0 + rng.randf() * 1.5
		draw_circle(Vector2(sx, sy), size, Color(1, 1, 1, brightness))

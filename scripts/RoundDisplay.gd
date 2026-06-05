extends Control
# ============================================================
# RoundDisplay.gd — ラウンド表示（演出強化版）
# ラウンド数、タイマー、勝利マーク、ラウンド開始/終了演出
# ============================================================

var round_num: int = 1
var timer_value: float = 99.0

# 演出用
var announcement_text: String = ""
var announcement_timer: float = 0.0
var announcement_max_time: float = 2.0
var announcement_scale: float = 0.0
var is_showing_announcement: bool = false

onready var round_label: Label = $RoundLabel
onready var timer_label: Label = $TimerLabel
onready var p1_wins: Label = $P1Wins
onready var p2_wins: Label = $P2Wins

func _ready() -> void:
	round_label.text = "ROUND " + str(Global.current_round)
	timer_label.text = str(int(timer_value))

func set_round(num: int) -> void:
	round_num = num
	if round_label:
		round_label.text = "ROUND " + str(num)

func set_timer(value: float) -> void:
	timer_value = value
	if timer_label:
		timer_label.text = str(int(value))

func set_p1_wins(wins: int) -> void:
	if p1_wins:
		var text = ""
		for i in range(wins):
			text += "● "
		p1_wins.text = text

func set_p2_wins(wins: int) -> void:
	if p2_wins:
		var text = ""
		for i in range(wins):
			text += "● "
		p2_wins.text = text

# ---- ラウンド開始アナウンス ----
func show_round_announcement(round_num: int) -> void:
	announcement_text = "ROUND " + str(round_num)
	announcement_max_time = 1.5
	announcement_timer = announcement_max_time
	announcement_scale = 0.0
	is_showing_announcement = true

func show_fight_announcement() -> void:
	announcement_text = "FIGHT!"
	announcement_max_time = 1.0
	announcement_timer = announcement_max_time
	announcement_scale = 0.0
	is_showing_announcement = true

func show_ko_announcement() -> void:
	announcement_text = "K.O."
	announcement_max_time = 2.0
	announcement_timer = announcement_max_time
	announcement_scale = 0.0
	is_showing_announcement = true

func show_winner_announcement(winner_name: String) -> void:
	announcement_text = winner_name + "\nWINS!"
	announcement_max_time = 3.0
	announcement_timer = announcement_max_time
	announcement_scale = 0.0
	is_showing_announcement = true

func _process(delta: float) -> void:
	if is_showing_announcement:
		announcement_timer -= delta
		var progress = 1.0 - (announcement_timer / announcement_max_time)
		
		if progress < 0.2:
			# 拡大フェーズ (0→1.2)
			announcement_scale = 1.2 * (progress / 0.2)
		elif progress < 0.5:
			# 最大サイズ維持
			announcement_scale = 1.2
		else:
			# 縮小+フェードアウト
			var fade_progress = (progress - 0.5) / 0.5
			announcement_scale = 1.2 * (1.0 - fade_progress * 0.5)
		
		if announcement_timer <= 0:
			is_showing_announcement = false
			announcement_scale = 0.0
		
		update()

func _draw() -> void:
	if not is_showing_announcement or announcement_text.empty():
		return
	
	var center = rect_size / 2
	var font_size = 48 * announcement_scale
	var alpha = 1.0
	
	if announcement_timer < announcement_max_time * 0.2:
		alpha = announcement_timer / (announcement_max_time * 0.2)
	
	# 輪郭線 (黒)
	var outline_color = Color(0, 0, 0, alpha)
	var text_color = Color(1, 0.8, 0, alpha)  # 金色
	
	if announcement_text == "K.O.":
		text_color = Color(1, 0.2, 0.1, alpha)  # 赤色
	elif announcement_text == "FIGHT!":
		text_color = Color(0.3, 1.0, 0.3, alpha)  # 緑色
	
	# フォントがないので、ラベルを使って代用
	# 代わりに丸や矩形で装飾
	# 背景の暗転オーバーレイ
	var bg_alpha = 0.0
	var progress = 1.0 - (announcement_timer / announcement_max_time)
	if progress < 0.1:
		bg_alpha = progress / 0.1 * 0.3
	elif progress > 0.7:
		bg_alpha = (1.0 - progress) / 0.3 * 0.3
	else:
		bg_alpha = 0.3
	
	draw_rect(Rect2(Vector2(0, 0), rect_size), Color(0, 0, 0, bg_alpha))
	
	# テキストはLabelを使うため_drawでは描画しない
	# 代わりにラベルを制御
	_announcement_label_update()

func _announcement_label_update() -> void:
	# ラウンドラベルをアナウンスとして使用
	if round_label and is_showing_announcement:
		round_label.text = announcement_text
		# フォントサイズ変更 (custom_constants/settingsでサイズ変更ができないため、
		# 矩形サイズで代用)
		var scale_factor = announcement_scale / 1.2
		round_label.rect_scale = Vector2(scale_factor, scale_factor)
		
		match announcement_text:
			"K.O.":
				round_label.add_color_override("font_color", Color(1, 0.2, 0.1, 1))
			"FIGHT!":
				round_label.add_color_override("font_color", Color(0.3, 1.0, 0.3, 1))
			_:
				round_label.add_color_override("font_color", Color(1, 0.8, 0, 1))
	elif round_label and not is_showing_announcement:
		round_label.rect_scale = Vector2(1, 1)
		round_label.text = "ROUND " + str(round_num)
		round_label.add_color_override("font_color", Color(1, 1, 1, 1))

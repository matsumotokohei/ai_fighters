extends Control
# ============================================================
# PauseMenu.gd — ポーズメニュー
# EscキーでポーズON/OFF、音量調整、リタイア機能
# BattleScene の UI CanvasLayer に配置して使用
# ============================================================

signal resume_game
signal retire_to_menu

# メニュー項目（コンソール的な選択肢）
enum MenuItem {
	RESUME,
	SOUND_SETTINGS,
	RETIRE,
	QUIT
}

var current_selection: int = MenuItem.RESUME
var is_pause_active: bool = false
var in_sound_settings: bool = false

# 音量スライダー用
var bgm_slider_value: float = 0.8
var se_slider_value: float = 0.7
var master_slider_value: float = 1.0
var sound_selection: int = 0  # 0=BGM, 1=SE, 2=Master, 3=Back

onready var menu_items: Array = [
	$VBoxContainer/ResumeBtn,
	$VBoxContainer/SoundBtn,
	$VBoxContainer/RetireBtn,
	$VBoxContainer/QuitBtn
]

func _ready() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # 最初は無効
	set_process_input(true)

func _input(event: InputEvent) -> void:
	# EscでポーズON/OFF（バトル中のみ）
	if event.is_action_pressed("menu_back"):
		var battle = get_parent().get_node("../BattleManager") if get_parent().has_node("../BattleManager") else null
		if not battle or not battle.has_method("toggle_pause"):
			battle = get_node("/root/BattleScene/BattleManager")
		if battle and battle.has_method("toggle_pause"):
			battle.toggle_pause()
	
	# ポーズ中のみの入力
	if not is_pause_active:
		return
	if not event.is_pressed():
		return
	if event.is_echo():
		return
	
	if in_sound_settings:
		_handle_sound_input(event)
	else:
		_handle_menu_input(event)

func _handle_menu_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu_up"):
		current_selection = (current_selection - 1 + menu_items.size()) % menu_items.size()
		_update_selection()
		SoundManager.play_se("cursor_move")
	elif event.is_action_pressed("menu_down"):
		current_selection = (current_selection + 1) % menu_items.size()
		_update_selection()
		SoundManager.play_se("cursor_move")
	elif event.is_action_pressed("menu_accept"):
		SoundManager.play_se("cursor_ok")
		match current_selection:
			MenuItem.RESUME:
				_resume()
			MenuItem.SOUND_SETTINGS:
				_enter_sound_settings()
			MenuItem.RETIRE:
				_retire()
			MenuItem.QUIT:
				_quit_game()

func _handle_sound_input(event: InputEvent) -> void:
	var step = 0.05
	if event.is_action_pressed("menu_up"):
		sound_selection = (sound_selection - 1 + 4) % 4
		SoundManager.play_se("cursor_move")
	elif event.is_action_pressed("menu_down"):
		sound_selection = (sound_selection + 1) % 4
		SoundManager.play_se("cursor_move")
	elif event.is_action_pressed("menu_left"):
		match sound_selection:
			0: bgm_slider_value = max(0.0, bgm_slider_value - step)
			1: se_slider_value = max(0.0, se_slider_value - step)
			2: master_slider_value = max(0.0, master_slider_value - step)
		_apply_sound_settings()
		SoundManager.play_se("cursor_move")
	elif event.is_action_pressed("menu_right"):
		match sound_selection:
			0: bgm_slider_value = min(1.0, bgm_slider_value + step)
			1: se_slider_value = min(1.0, se_slider_value + step)
			2: master_slider_value = min(1.0, master_slider_value + step)
		_apply_sound_settings()
		SoundManager.play_se("cursor_move")
	elif event.is_action_pressed("menu_back") or event.is_action_pressed("menu_accept"):
		if sound_selection == 3:  # Back
			sound_selection = 0
			in_sound_settings = false
			_update_selection()
			SoundManager.play_se("cursor_cancel")
	_update_sound_display()

func _update_selection() -> void:
	for i in range(menu_items.size()):
		var btn = menu_items[i]
		if btn and is_instance_valid(btn):
			btn.modulate = Color(1, 1, 0, 1) if i == current_selection else Color(1, 1, 1, 0.6)

func _enter_sound_settings() -> void:
	in_sound_settings = true
	sound_selection = 0
	bgm_slider_value = SoundManager.bgm_volume
	se_slider_value = SoundManager.se_volume
	master_slider_value = SoundManager.master_volume
	_update_sound_display()

func _apply_sound_settings() -> void:
	SoundManager.set_bgm_volume(bgm_slider_value)
	SoundManager.set_se_volume(se_slider_value)
	SoundManager.set_master_volume(master_slider_value)
	_update_sound_display()

func _update_sound_display() -> void:
	if not is_pause_active:
		return
	# テキスト表示は _draw で行う（update()で再描画）
	update()

func _resume() -> void:
	emit_signal("resume_game")
	_hide_pause()

func _retire() -> void:
	emit_signal("retire_to_menu")
	_hide_pause()
	# get_tree().paused は呼び出し元で管理
	get_tree().change_scene("res://scenes/MainMenu.tscn")

func _quit_game() -> void:
	_hide_pause()
	get_tree().quit()

func show_pause() -> void:
	is_pause_active = true
	current_selection = MenuItem.RESUME
	in_sound_settings = false
	mouse_filter = Control.MOUSE_FILTER_STOP  # 入力をブロック
	show()
	_update_selection()
	update()

func _hide_pause() -> void:
	is_pause_active = false
	in_sound_settings = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()

# ---- 描画 ----
func _draw() -> void:
	if not is_pause_active:
		return
	
	var rect = get_rect()
	
	# 暗幕（半透明黒）
	draw_rect(Rect2(Vector2.ZERO, rect.size), Color(0, 0, 0, 0.7))
	
	# タイトル
	var title = "PAUSE"
	var title_pos = Vector2(rect.size.x / 2.0, rect.size.y * 0.15)
	draw_string(get_font(""), title_pos, title, Color(1, 1, 1, 1), 64)
	
	if in_sound_settings:
		_draw_sound_settings(rect)
	else:
		_draw_menu_items(rect)

func _draw_menu_items(rect: Rect2) -> void:
	var font = get_font("")
	var labels = ["Resume (Enter)", "Sound Settings", "Retire to Menu", "Quit Game"]
	var start_y = rect.size.y * 0.3
	var spacing = rect.size.y * 0.1
	
	for i in range(labels.size()):
		var y = start_y + i * spacing
		var color = Color(1, 1, 0, 1) if i == current_selection else Color(1, 1, 1, 0.6)
		var prefix = "> " if i == current_selection else "  "
		var pos = Vector2(rect.size.x * 0.35, y)
		draw_string(font, pos, prefix + labels[i], color, 28)

func _draw_sound_settings(rect: Rect2) -> void:
	var font = get_font("")
	var labels = ["BGM Volume", "SE Volume", "Master Volume", "Back"]
	var values = [bgm_slider_value, se_slider_value, master_slider_value]
	var start_y = rect.size.y * 0.3
	var spacing = rect.size.y * 0.1
	
	for i in range(labels.size()):
		var y = start_y + i * spacing
		var color = Color(1, 1, 0, 1) if i == sound_selection else Color(1, 1, 1, 0.6)
		var prefix = "> " if i == sound_selection else "  "
		
		if i < 3:  # スライダー項目
			var bar_width = rect.size.x * 0.3
			var bar_height = 20
			var bar_x = rect.size.x * 0.45
			var bar_y = y - 10
			# 背景バー
			draw_rect(Rect2(bar_x, bar_y, bar_width, bar_height), Color(0.3, 0.3, 0.3, 1))
			# 値バー
			var fill_width = bar_width * values[i]
			draw_rect(Rect2(bar_x, bar_y, fill_width, bar_height), Color(0.2, 0.6, 0.2, 1))
			# ラベル
			draw_string(font, Vector2(rect.size.x * 0.15, y), prefix + labels[i] + ": " + str(int(values[i] * 100)) + "%", color, 24)
		else:  # Back ボタン
			draw_string(font, Vector2(rect.size.x * 0.45, y), prefix + labels[i], color, 28)
	
	# 操作案内
	var hint = "← → Adjust  |  ESC/Enter: Back"
	draw_string(font, Vector2(rect.size.x * 0.3, rect.size.y * 0.9), hint, Color(0.8, 0.8, 0.8, 0.8), 20)

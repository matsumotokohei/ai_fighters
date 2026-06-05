extends Control
# ============================================================
# CharacterSelect.gd — キャラクター選択画面 (改良版)
# 棒人間プレビュー表示、フォント拡大、入力改善
# ============================================================

const CHAR_COLS: int = 5
const CHAR_ROWS: int = 4
const CHAR_COUNT: int = 20

var p1_selection: int = 0
var p2_selection: int = 1
var p1_locked: bool = false
var p2_locked: bool = false
var ready_to_start: bool = false

# プレビュー描画用
var _hovered_index: int = -1   # P1 マウスホバー中キャラ (-1 = なし)
var _hovered_index_p2: int = -1 # P2 マウスホバー中キャラ (-1 = なし)

onready var grid_container: GridContainer = $GridContainer
onready var p1_name_label: Label = $P1Name
onready var p2_name_label: Label = $P2Name
onready var start_btn: Button = $StartBtn
onready var info_label: Label = $InfoLabel
onready var desc_label: Label = $Description
onready var p1_preview = $P1PreviewPanel
onready var p2_preview = $P2PreviewPanel
onready var p1_char_name_label: Label = $P1PreviewPanel/CharName
onready var p1_char_type_label: Label = $P1PreviewPanel/CharType
onready var p1_specials_label: Label = $P1PreviewPanel/Specials
onready var p2_char_name_label: Label = $P2PreviewPanel/CharName
onready var p2_char_type_label: Label = $P2PreviewPanel/CharType
onready var p2_specials_label: Label = $P2PreviewPanel/Specials

var char_buttons: Array = []
var font_large: Font = null
var font_medium: Font = null

# デバッグ用: 画面上にキー入力を表示
var debug_label: Label = null

func _ready() -> void:
	_setup_fonts()
	_build_grid()
	_update_ui()
	
	# デバッグラベル作成（常時表示、キー入力が届いているか確認用）
	debug_label = Label.new()
	debug_label.text = "DEBUG: キー入力待機中..."
	debug_label.add_color_override("font_color", Color(1, 1, 0))
	debug_label.rect_position = Vector2(10, 10)
	debug_label.rect_min_size = Vector2(600, 100)
	add_child(debug_label)
	
	# キャラセレBGM再生
	SoundManager.play_bgm("charselect")
	
	# スタートボタン
	start_btn.connect("pressed", self, "_on_start_pressed")
	start_btn.disabled = true
	
	# VS CPU モードの場合、P2を自動選択（ロック済み状態）
	if Global.game_mode == Global.GameMode.VS_CPU:
		p2_selection = randi() % CHAR_COUNT
		p2_locked = true
		_update_ui()
		info_label.text = "VS CPU — WASDで移動 / UまたはJで決定"
		_check_ready()
	else:
		info_label.text = "VS PLAYER — P1:WASD+UJ / P2:矢印+ZV  決定後SPACEで開始"
	
	# 自動スクリーンショット
	Global.auto_screenshot("02_charselect", 1.0)

func _setup_fonts() -> void:
	# DynamicFont を作成して全ラベル・ボタンに適用
	var font_data = load("res://fonts/Lato-Medium.ttf")
	if not font_data:
		return
	
	font_large = _make_dynamic_font(font_data, 28)
	font_medium = _make_dynamic_font(font_data, 20)
	var font_small = _make_dynamic_font(font_data, 16)
	var font_title = _make_dynamic_font(font_data, 36)
	
	# タイトル
	var title = $Title
	if title:
		title.add_font_override("font", font_title)
	
	# P1/P2 名前ラベル
	p1_name_label.add_font_override("font", font_large)
	p2_name_label.add_font_override("font", font_large)
	
	# 説明ラベル
	desc_label.add_font_override("font", font_medium)
	info_label.add_font_override("font", font_small)
	
	# P1 プレビューパネル内
	p1_char_name_label.add_font_override("font", font_large)
	p1_char_type_label.add_font_override("font", font_small)
	p1_specials_label.add_font_override("font", font_small)
	
	# P2 プレビューパネル内
	p2_char_name_label.add_font_override("font", font_large)
	p2_char_type_label.add_font_override("font", font_small)
	p2_specials_label.add_font_override("font", font_small)
	
	# スタートボタン
	start_btn.add_font_override("font", font_large)

func _make_dynamic_font(font_data, size: int) -> DynamicFont:
	var f = DynamicFont.new()
	f.font_data = font_data
	f.size = size
	f.outline_size = 1
	f.outline_color = Color(0, 0, 0, 0.3)
	return f

func _build_grid() -> void:
	var cd = CharacterData
	for i in range(CHAR_COUNT):
		var btn = Button.new()
		btn.text = cd.get_character_name(i)
		btn.rect_min_size = Vector2(160, 48)
		btn.connect("pressed", self, "_on_char_pressed", [i])
		btn.connect("mouse_entered", self, "_on_char_hover", [i])
		btn.focus_mode = Control.FOCUS_NONE  # フォーカスを無効化（キー入力干渉防止）
		if font_medium:
			btn.add_font_override("font", font_medium)
		grid_container.add_child(btn)
		char_buttons.append(btn)
		
		# 簡易的な色分け
		var char_data = cd.get_character(i)
		var color = char_data.get("colors", {}).get("body", Color(1,1,1))
		btn.modulate = color.linear_interpolate(Color(1,1,1), 0.4)

func _unhandled_input(event: InputEvent) -> void:
	# デバッグ: 受信した全イベントを画面上＋コンソールに表示
	var event_type = "?"
	if event is InputEventKey:
		event_type = "Key"
	elif event is InputEventMouseButton:
		event_type = "MouseBtn"
	elif event is InputEventMouseMotion:
		event_type = "MouseMove"
	elif event is InputEventJoypadButton:
		event_type = "JoyBtn"
	elif event is InputEventJoypadMotion:
		event_type = "JoyAxis"
	var debug_msg = "Event: " + event_type
	
	var is_key_event = event is InputEventKey
	if is_key_event:
		var ek0 = event as InputEventKey
		var kn0 = OS.get_scancode_string(ek0.scancode)
		debug_msg += " KEY: " + kn0 + " (scancode=" + str(ek0.scancode) + ")"
		if not ek0.pressed:
			debug_msg += " (release)"
			# release はラベルを上書きせず、print のみ
			print("[INPUT] ", debug_msg)
			return
		if debug_label:
			debug_label.text = debug_msg
		print("[INPUT] ", debug_msg)
	else:
		# キー以外のイベントはラベルのみ更新してスルー
		if debug_label:
			debug_label.text = debug_msg
		return
	
	var ek = event as InputEventKey
	var sc = ek.scancode
	var keyname = OS.get_scancode_string(sc)
	
	# どのアクションにマッチするかスキャンコード直接比較
	var action_msg = ""
	# P1: WASD + U/J
	if sc == 68: action_msg += " [p1_right]"    # D
	elif sc == 65: action_msg += " [p1_left]"    # A
	elif sc == 83: action_msg += " [p1_down]"    # S
	elif sc == 87: action_msg += " [p1_up]"      # W
	elif sc == 85: action_msg += " [p1_lp]"      # U
	elif sc == 74: action_msg += " [p1_lk]"      # J
	# P2: 矢印 + Z/V
	elif sc == 16777233: action_msg += " [p2_right]"  # Right
	elif sc == 16777231: action_msg += " [p2_left]"   # Left
	elif sc == 16777234: action_msg += " [p2_down]"   # Down
	elif sc == 16777232: action_msg += " [p2_up]"     # Up
	elif sc == 90: action_msg += " [p2_lp]"           # Z
	elif sc == 86: action_msg += " [p2_lk]"           # V
	# 共通
	elif sc == 16777221 or sc == 32: action_msg += " [menu_accept]"  # Enter / Space
	elif sc == 16777217: action_msg += " [menu_back]"                # Escape
	# デバッグ
	elif sc == 16777253: action_msg += " [debug_log]"                 # F10
	
	if action_msg != "":
		print("[INPUT] ->" + action_msg)
		# release で上書きされないように ★ を付けて強調表示
		if debug_label:
			debug_label.text = "★ " + keyname + action_msg + " ★"
	
	# ---- P1 ----
	if not p1_locked:
		if sc == 68:  # D = right
			_move_cursor(0, 1, 0)
			get_tree().set_input_as_handled()
		elif sc == 65:  # A = left
			_move_cursor(0, -1, 0)
			get_tree().set_input_as_handled()
		elif sc == 83:  # S = down
			_move_cursor(0, 0, 1)
			get_tree().set_input_as_handled()
		elif sc == 87:  # W = up
			_move_cursor(0, 0, -1)
			get_tree().set_input_as_handled()
		elif sc == 85 or sc == 74:  # U or J = lock
			p1_locked = true
			SoundManager.play_se("cursor_ok")
			_update_ui()
			_check_ready()
			get_tree().set_input_as_handled()
	
	# ---- P2 (VS Player モードのみ) ----
	if Global.game_mode == Global.GameMode.VS_PLAYER and not p2_locked:
		if sc == 16777233:  # Right
			_move_cursor(1, 1, 0)
			get_tree().set_input_as_handled()
		elif sc == 16777231:  # Left
			_move_cursor(1, -1, 0)
			get_tree().set_input_as_handled()
		elif sc == 16777234:  # Down
			_move_cursor(1, 0, 1)
			get_tree().set_input_as_handled()
		elif sc == 16777232:  # Up
			_move_cursor(1, 0, -1)
			get_tree().set_input_as_handled()
		elif sc == 90 or sc == 86:  # Z or V = lock
			p2_locked = true
			SoundManager.play_se("cursor_ok")
			_update_ui()
			_check_ready()
			get_tree().set_input_as_handled()
	
	# ---- 共通 ----
	if sc == 16777221 or sc == 32:  # Enter or Space
		if ready_to_start:
			_on_start_pressed()
		get_tree().set_input_as_handled()
	
	if sc == 16777217:  # Escape
		SoundManager.play_se("cursor_cancel")
		SceneManager.goto_scene("res://scenes/MainMenu.tscn")
		get_tree().set_input_as_handled()
	
	# ---- デバッグ: F10 (sc=16777253) ----
	if sc == 16777253:
		var f = File.new()
		var path = "user://debug_log.txt"
		var err = f.open(path, File.WRITE)
		if err == OK:
			f.store_line("=== DEBUG LOG ===")
			f.store_line("Time: " + str(OS.get_system_time_secs()))
			if debug_label:
				f.store_line("DebugLabel: " + debug_label.text)
			f.store_line("p1_locked=" + str(p1_locked) + " p2_locked=" + str(p2_locked))
			f.store_line("p1_selection=" + str(p1_selection) + " p2_selection=" + str(p2_selection))
			f.store_line("ready_to_start=" + str(ready_to_start))
			f.close()
			var abs_path = ProjectSettings.globalize_path(path)
			print("[DEBUG] Log saved to: ", abs_path, " (err=", err, ")")
			if debug_label:
				debug_label.text = "DEBUG: Saved to user://debug_log.txt (F10)"
		else:
			print("[DEBUG] FAILED to open file: err=", err)
			if debug_label:
				debug_label.text = "DEBUG: File write FAILED! err=" + str(err)
		get_tree().set_input_as_handled()

func _process(delta: float) -> void:
	# カーソル表示更新（毎フレーム）
	_update_cursors()
	# プレビュー更新
	_update_preview()

func _move_cursor(player: int, dx: int, dy: int) -> void:
	SoundManager.play_se("cursor_move")
	var sel = p1_selection if player == 0 else p2_selection
	if dy != 0:
		sel = int(clamp(sel + dy * CHAR_COLS, 0, CHAR_COUNT - 1))
	elif dx != 0:
		var row = sel / CHAR_COLS
		var col = sel % CHAR_COLS
		col = int(clamp(col + dx, 0, CHAR_COLS - 1))
		sel = row * CHAR_COLS + col
		sel = min(sel, CHAR_COUNT - 1)
	
	if player == 0:
		p1_selection = sel
	else:
		p2_selection = sel
	_update_ui()

func _check_ready() -> void:
	if p1_locked and p2_locked and not ready_to_start:
		ready_to_start = true
		start_btn.disabled = false
		start_btn.text = "START!"
		if Global.game_mode == Global.GameMode.VS_CPU:
			info_label.text = "SPACE または ENTER で VS CPU 開始！"
		else:
			info_label.text = "SPACE または ENTER で対戦開始！"

func _update_cursors() -> void:
	# カーソル表示は _draw で行うため最前面で更新
	update()

func _draw() -> void:
	# P1カーソル（緑の三角）
	if not p1_locked and p1_selection < char_buttons.size():
		var btn = char_buttons[p1_selection]
		var pos = btn.rect_global_position - rect_global_position
		var s = btn.rect_size
		# 左側に緑の三角
		var pts = PoolVector2Array([
			pos + Vector2(-12, s.y * 0.2),
			pos + Vector2(-12, s.y * 0.8),
			pos + Vector2(-2, s.y * 0.5)
		])
		draw_colored_polygon(pts, Color(0.2, 1.0, 0.2, 0.9))
	
	# P2カーソル（赤の三角）
	if Global.game_mode == Global.GameMode.VS_PLAYER and not p2_locked and p2_selection < char_buttons.size():
		var btn = char_buttons[p2_selection]
		var pos = btn.rect_global_position - rect_global_position
		var s = btn.rect_size
		# 右側に赤の三角
		var pts = PoolVector2Array([
			pos + Vector2(s.x + 2, s.y * 0.2),
			pos + Vector2(s.x + 2, s.y * 0.8),
			pos + Vector2(s.x + 12, s.y * 0.5)
		])
		draw_colored_polygon(pts, Color(1.0, 0.2, 0.2, 0.9))
	
	# P1決定マーク（緑のチェック）
	if p1_locked and p1_selection < char_buttons.size():
		var btn = char_buttons[p1_selection]
		var pos = btn.rect_global_position - rect_global_position
		var s = btn.rect_size
		draw_circle(pos + Vector2(s.x + 20, s.y * 0.5), 8, Color(0.2, 1.0, 0.2, 0.8))
	
	# P2決定マーク（赤のチェック）
	if p2_locked and p2_selection < char_buttons.size():
		var btn = char_buttons[p2_selection]
		var pos = btn.rect_global_position - rect_global_position
		var s = btn.rect_size
		draw_circle(pos + Vector2(s.x + 20, s.y * 0.5), 8, Color(1.0, 0.2, 0.2, 0.8))

func _update_preview() -> void:
	var cd = CharacterData
	if not cd:
		return
	
	# ---- P1 プレビュー ----
	var p1_idx = _hovered_index if (_hovered_index >= 0 and _hovered_index < cd.get_character_count()) else p1_selection
	if p1_idx >= 0 and p1_idx < cd.get_character_count():
		p1_preview.char_index = p1_idx
		_update_preview_panel(p1_idx, p1_char_name_label, p1_char_type_label, p1_specials_label)
	
	# ---- P2 プレビュー ----
	var p2_idx = _hovered_index_p2 if (_hovered_index_p2 >= 0 and _hovered_index_p2 < cd.get_character_count()) else p2_selection
	if p2_idx >= 0 and p2_idx < cd.get_character_count():
		p2_preview.char_index = p2_idx
		_update_preview_panel(p2_idx, p2_char_name_label, p2_char_type_label, p2_specials_label)
	
	# 説明（P1選択中キャラの説明を表示）
	var desc_idx = _hovered_index if (_hovered_index >= 0 and _hovered_index < cd.get_character_count()) else p1_selection
	if desc_idx >= 0 and desc_idx < cd.get_character_count():
		var data = cd.get_character(desc_idx)
		desc_label.text = data.get("description", "")

func _update_preview_panel(idx: int, name_label: Label, type_label: Label, specials_label: Label) -> void:
	var cd = CharacterData
	var data = cd.get_character(idx)
	
	name_label.text = data.get("name", "???")
	
	var arch_map = {
		"all_rounder": "バランス型", "speed": "スピード型", "grappler": "投げ型",
		"mixup": "撹乱型", "zoner": "遠距離型", "setplay": "設置型",
		"counter": "カウンター型", "heavy": "重量級", "mobile": "機動型",
		"command": "コマンド型", "long_reach": "リーチ型", "stealth": "ステルス型",
		"armor": "鎧型", "rushdown": "突進型", "tricky": "トリッキー型",
		"area": "範囲型", "speedster": "高速型", "trap": "罠型",
		"summoner": "召喚型", "random": "ランダム型"
	}
	var arch = arch_map.get(data.get("archetype", ""), data.get("archetype", ""))
	type_label.text = arch
	
	# 必殺技一覧
	var moves = data.get("special_moves", [])
	var txt = ""
	for m in moves:
		txt += m.get("name", "") + "  "
	specials_label.text = txt.strip_edges()

func _on_char_pressed(index: int) -> void:
	if not p1_locked:
		p1_selection = index
		p1_locked = true
	elif not p2_locked:
		p2_selection = index
		p2_locked = true
	_update_ui()

func _on_char_hover(index: int) -> void:
	_hovered_index = index
	_update_preview()
	update()  # 再描画

func _update_ui() -> void:
	var cd = CharacterData
	if not cd:
		return
	
	p1_name_label.text = "P1: " + cd.get_character_name(p1_selection)
	if Global.game_mode == Global.GameMode.VS_CPU:
		p2_name_label.text = "CPU: " + cd.get_character_name(p2_selection)
	else:
		p2_name_label.text = "P2: " + cd.get_character_name(p2_selection)
	
	# プレビューを更新
	_update_preview()
	
	# ボタンハイライト
	for i in range(char_buttons.size()):
		var btn = char_buttons[i]
		if i == p1_selection and p1_locked:
			btn.modulate = Color(0.3, 1.0, 0.3)
		elif i == p2_selection and p2_locked:
			btn.modulate = Color(1.0, 0.3, 0.3)
		else:
			var data = cd.get_character(i)
			var color = data.get("colors", {}).get("body", Color(1,1,1))
			btn.modulate = color.linear_interpolate(Color(1,1,1), 0.4)
	
	update()  # カーソル再描画

# ============================================================
# 自動テスト用公開メソッド
# ============================================================

func _force_select_character(index: int) -> void:
	"""自動テスト用: P1の選択キャラを変更"""
	if index >= 0 and index < char_buttons.size():
		p1_selection = index
		_update_ui()

func _force_lock_p1() -> void:
	"""自動テスト用: P1を強制決定"""
	p1_locked = true
	_update_ui()
	_check_ready()

func _on_start_pressed() -> void:
	print("[START] _on_start_pressed called, ready_to_start=", ready_to_start)
	if not ready_to_start:
		print("[START] blocked: not ready")
		return
	
	SoundManager.play_se("cursor_ok")
	SoundManager.stop_bgm()
	Global.player1_char_index = p1_selection
	Global.player2_char_index = p2_selection
	print("[START] Set P1=", p1_selection, " P2=", p2_selection)
	
	# change_scene を直接使用（SceneManager経由だとtransition_activeでブロックされる可能性がある）
	print("[START] Calling get_tree().change_scene...")
	var err = get_tree().change_scene("res://scenes/BattleScene.tscn")
	print("[START] change_scene result: ", err)

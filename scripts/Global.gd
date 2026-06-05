extends Node
# ============================================================
# Global.gd — オートロード
# ゲーム全体の状態管理、対戦設定、スコア管理、デバッグ機能
# ============================================================

# 対戦モード
enum GameMode { VS_PLAYER, VS_CPU }

# デバッグモード
var debug_mode: bool = true
var debug_overlay_visible: bool = false

# フレーム記録（F7 でON/OFF）
var frame_recording: bool = false
var frame_counter: int = 0
var _frame_rec_dir: String = ""

# 現在の設定
var game_mode: int = GameMode.VS_CPU
var player1_char_index: int = 0
var player2_char_index: int = 1
var difficulty: int = 1  # 0=Easy, 1=Normal, 2=Hard, 3=Expert
var round_format: int = 3  # 先取ラウンド数
var round_time: float = 99.0  # ラウンド制限時間
var current_round: int = 1
var max_rounds: int = 3

# P1/P2 スコア
var p1_score: int = 0
var p2_score: int = 0

# 両方の勝ちラウンド数
var p1_rounds_won: int = 0
var p2_rounds_won: int = 0

# 一時停止状態
var is_paused: bool = false

# トレーニングモード
var training_mode: bool = false
# トレーニングガードモード: 0=OFF, 1=STAND BLOCK, 2=CROUCH BLOCK
var training_guard_mode: int = 0

# 戦績統計（リザルト画面表示用）
var match_stats: Dictionary = {}  # { "p1": {"max_combo": 0, "total_damage": 0, "finish_move": ""}, "p2": {...} }

func update_match_stats(player_idx: int, combo_count: int, damage: int, move_name: String = "") -> void:
	var key = "p1" if player_idx == 0 else "p2"
	if not match_stats.has(key):
		match_stats[key] = {"max_combo": 0, "total_damage": 0, "finish_move": ""}
	var stats = match_stats[key]
	if combo_count > stats["max_combo"]:
		stats["max_combo"] = combo_count
	stats["total_damage"] += damage
	if move_name != "":
		stats["finish_move"] = move_name

func reset_match_stats() -> void:
	match_stats = {}

func _process(_delta: float) -> void:
	# フレーム記録中は毎フレームPNG保存
	if frame_recording:
		_capture_frame()

func _input(event: InputEvent) -> void:
	# デバッグキー
	if event.is_action_pressed("debug_toggle"):
		debug_mode = not debug_mode
		print("[DEBUG] Debug mode: ", "ON" if debug_mode else "OFF")
	
	if event.is_action_pressed("debug_overlay"):
		debug_overlay_visible = not debug_overlay_visible
		print("[DEBUG] Overlay: ", "ON" if debug_overlay_visible else "OFF")
	
	if event.is_action_pressed("debug_heal"):
		_heal_all_fighters()
	
	if event.is_action_pressed("debug_info"):
		_print_debug_info()
	
	if event.is_action_pressed("debug_training"):
		training_mode = not training_mode
		if training_mode:
			_heal_all_fighters()
			_reset_training_positions()
			print("[TRAINING] ========================================")
			print("[TRAINING] Training mode ENABLED")
			print("[TRAINING] Available controls:")
			print("[TRAINING]   F9  = Reset positions")
			print("[TRAINING]   F10 = Cycle guard mode (OFF→STAND→CROUCH)")
			print("[TRAINING]   F11 = Toggle training mode OFF")
			print("[TRAINING] ========================================")
		else:
			print("[TRAINING] Training mode DISABLED")
	
	# F9: トレーニング位置リセット
	if event.is_action_pressed("training_reset"):
		if training_mode:
			_reset_training_positions()
		else:
			print("[TRAINING] Not in training mode (press F11 to enable)")

	# F10: トレーニングガードモード切替
	if event.is_action_pressed("training_guard"):
		if training_mode:
			training_guard_mode = (training_guard_mode + 1) % 3
			var mode_names = ["OFF", "STAND BLOCK", "CROUCH BLOCK"]
			print("[TRAINING] Guard mode: ", mode_names[training_guard_mode])
		else:
			print("[TRAINING] Not in training mode (press F11 to enable)")

	# F5: スクリーンショット撮影
	if event.is_action_pressed("debug_screenshot"):
		_take_screenshot()
	
	# F6: 自動テスト開始
	if event.is_action_pressed("debug_autotest"):
		print("[DEBUG] Auto-test triggered by F6")
		run_auto_test()
	
	# F7: フレーム記録 ON/OFF
	if event.is_action_pressed("debug_framerec"):
		frame_recording = not frame_recording
		if frame_recording:
			_setup_frame_recording()
			print("[DEBUG] Frame recording STARTED -> saving to %s" % _frame_rec_dir)
		else:
			print("[DEBUG] Frame recording STOPPED. Total frames: %d" % frame_counter)
	
	# F8: ボーダーレスウィンドウ トグル
	if event.is_action_pressed("debug_borderless"):
		var new_val = not OS.is_window_borderless()
		OS.set_borderless_window(new_val)
		print("[DEBUG] Borderless window: ", "ON" if new_val else "OFF")

func _print_debug_info() -> void:
	print("\n===== DEBUG INFO =====")
	print("Game Mode: ", "VS Player" if game_mode == GameMode.VS_PLAYER else "VS CPU")
	print("P1: ", CharacterData.get_character_name(player1_char_index), " (Wins: ", p1_rounds_won, ")")
	print("P2: ", CharacterData.get_character_name(player2_char_index), " (Wins: ", p2_rounds_won, ")")
	print("Round: ", current_round)
	print("======================\n")

func _take_screenshot(suffix: String = "") -> String:
	"""スクリーンショットを撮影しファイル名を返す（screenshots/ ディレクトリに保存）"""
	var viewport = get_viewport()
	if not viewport:
		return ""
	var image = viewport.get_texture().get_data()
	if not image:
		return ""
	image.flip_y()  # GodotのテクスチャはY軸反転しているため補正
	
	# screenshots/ ディレクトリを確保
	var dir = Directory.new()
	if not dir.dir_exists("screenshots"):
		dir.make_dir("screenshots")
	
	var dt = OS.get_datetime()
	var name_part = suffix if suffix else "manual"
	var filename = "screenshots/screenshot_%s_%04d%02d%02d_%02d%02d%02d.png" % [
		name_part,
		dt.year, dt.month, dt.day,
		dt.hour, dt.minute, dt.second
	]
	var err = image.save_png(filename)
	if err == OK:
		print("[SCREENSHOT] Saved: ", filename)
	else:
		print("[SCREENSHOT] Failed: ", filename, " error=", err)
	return filename

func auto_screenshot(suffix: String, delay: float = 1.0) -> void:
	"""指定秒数待ってからスクリーンショットを自動撮影"""
	yield(get_tree().create_timer(delay), "timeout")
	_take_screenshot(suffix)

# ============================================================
# キー入力シミュレーション（自動テスト用）
# ============================================================

func simulate_key(scancode: int) -> void:
	"""指定スキャンコードのキー入力をシミュレートする"""
	var press = InputEventKey.new()
	press.scancode = scancode
	press.pressed = true
	Input.parse_input_event(press)
	
	var release = InputEventKey.new()
	release.scancode = scancode
	release.pressed = false
	Input.parse_input_event(release)

func simulate_action(action_name: String) -> void:
	"""指定アクション名の入力をスキャンコード直指定でシミュレートする"""
	var sc: int = -1
	match action_name:
		# P1 移動 (WASD)
		"p1_left":   sc = 65   # A
		"p1_right":  sc = 68   # D
		"p1_up":     sc = 87   # W
		"p1_down":   sc = 83   # S
		# P1 攻撃 (U/I/O/J/K/L)
		"p1_lp":     sc = 85   # U
		"p1_mp":     sc = 73   # I
		"p1_hp":     sc = 79   # O
		"p1_lk":     sc = 74   # J
		"p1_mk":     sc = 75   # K
		"p1_hk":     sc = 76   # L
		# P2 移動 (矢印キー)
		"p2_left":   sc = 16777231
		"p2_right":  sc = 16777233
		"p2_up":     sc = 16777232
		"p2_down":   sc = 16777234
		# P2 攻撃 (Z/X/C/V/B/N)
		"p2_lp":     sc = 90   # Z
		"p2_mp":     sc = 88   # X
		"p2_hp":     sc = 67   # C
		"p2_lk":     sc = 86   # V
		"p2_mk":     sc = 66   # B
		"p2_hk":     sc = 78   # N
		# メニュー
		"menu_accept": sc = 32   # SPACE
		"menu_back":   sc = 16777217  # ESC
	
	if sc >= 0:
		simulate_key(sc)
		print("[SIMULATE] Action: ", action_name, " -> scancode ", sc)
	else:
		print("[SIMULATE] Unknown action: ", action_name)

# ============================================================
# 自動テスト（全画面を巡回してスクリーンショット撮影）
# ============================================================

func run_auto_test() -> void:
	"""ゲームの全画面を自動巡回しスクリーンショットを撮影する"""
	print("\n========================================")
	print("[AUTO_TEST] Starting automatic test")
	print("========================================")
	
	# Stage 1: メインメニュー（_readyのauto_screenshotで撮影済み）
	yield(get_tree().create_timer(1.0), "timeout")
	
	# メインメニューでEnter → CharacterSelectへ
	print("[AUTO_TEST] Stage 1 -> Navigating to CharacterSelect")
	var err_cs = get_tree().change_scene("res://scenes/CharacterSelect.tscn")
	print("[AUTO_TEST] change_scene to CharacterSelect: ", err_cs)
	
	# Stage 2: キャラクター選択画面
	# シーン遷移完了を待つ
	yield(get_tree().create_timer(2.0), "timeout")
	
	# 既にP2はVS_CPUで自動ロックされているはず
	# P1カーソルを右に2回移動
	print("[AUTO_TEST] Stage 2 -> Setting P1 character")
	var cs = get_tree().current_scene
	if cs and cs.has_method("_force_select_character"):
		cs._force_select_character(3)  # Shadowを選択
	elif cs:
		# 直接プロパティを変更
		cs.p1_selection = 3
		cs._update_ui()
	
	# 追加スクリーンショット（カーソル移動後）
	yield(get_tree().create_timer(0.5), "timeout")
	_take_screenshot("02b_charselect_moved")
	
	# P1を決定
	if cs and cs.has_method("_force_lock_p1"):
		cs._force_lock_p1()
	else:
		cs.p1_locked = true
		cs._update_ui()
		cs._check_ready()
	
	# Stage 3: 決定後のスクリーンショット
	yield(get_tree().create_timer(1.0), "timeout")
	_take_screenshot("02c_charselect_locked")
	
	# 対戦開始
	print("[AUTO_TEST] Stage 3 -> Starting battle")
	print("[AUTO_TEST] cs=", cs, " ready_to_start=", cs.ready_to_start if cs else "N/A")
	if cs and cs.has_method("_on_start_pressed"):
		cs._on_start_pressed()
	
	# Stage 4: 対戦画面
	yield(get_tree().create_timer(3.0), "timeout")
	_take_screenshot("03b_battle_action")
	
	# 対戦中に何か操作（Fighterがいる場合）
	print("[AUTO_TEST] Stage 4 -> Checking battle state")
	var fighters = get_tree().get_nodes_in_group("fighters")
	if fighters.size() >= 1:
		print("[AUTO_TEST] Found ", fighters.size(), " fighters")
		# 対戦中のスクリーンショット
		_take_screenshot("03c_battle_ready")
	
	yield(get_tree().create_timer(1.0), "timeout")
	
	print("\n========================================")
	print("[AUTO_TEST] Test complete!")
	print("========================================")

func _setup_frame_recording() -> void:
	"""フレーム記録の準備（ディレクトリ作成・カウンタリセット）"""
	frame_counter = 0
	var dt = OS.get_datetime()
	_frame_rec_dir = "debug_frames/%04d%02d%02d_%02d%02d%02d" % [
		dt.year, dt.month, dt.day,
		dt.hour, dt.minute, dt.second
	]
	# ディレクトリ作成
	var dir = Directory.new()
	if not dir.dir_exists("debug_frames"):
		dir.make_dir("debug_frames")
	if not dir.dir_exists(_frame_rec_dir):
		dir.make_dir(_frame_rec_dir)
	print("[DEBUG] Frame recording directory: %s" % _frame_rec_dir)

func _capture_frame() -> void:
	"""現在のフレームをPNG保存（1フレームに1回呼ばれる）"""
	var viewport = get_viewport()
	if not viewport:
		return
	var image = viewport.get_texture().get_data()
	if not image:
		return
	image.flip_y()
	# ゼロ埋め6桁の連番（最大999,999フレーム）
	var filename = "%s/frame_%06d.png" % [_frame_rec_dir, frame_counter]
	var err = image.save_png(filename)
	if err == OK:
		frame_counter += 1
		# 100フレームごとに進捗表示（スパム防止）
		if frame_counter % 100 == 0:
			print("[FRAMEREC] Captured %d frames..." % frame_counter)
	else:
		print("[FRAMEREC] FAILED at frame %d: error=%d" % [frame_counter, err])
		# 1回失敗したら記録停止（ディスク容量切れ等）
		frame_recording = false
		print("[FRAMEREC] Recording stopped due to error")

func _heal_all_fighters() -> void:
	var tree = get_tree()
	if not tree:
		return
	var fighters = tree.get_nodes_in_group("fighters")
	for f in fighters:
		if f.has_method("reset_round"):
			f.health = f.max_health
			f.emit_signal("health_changed", f.health, f.max_health)
			print("[DEBUG] Healed: ", f.name)

func _reset_training_positions() -> void:
	var tree = get_tree()
	if not tree:
		return
	var battle = tree.get_current_scene()
	if battle and battle.has_method("reset_positions"):
		battle.reset_positions()
		print("[TRAINING] Positions reset")
	elif battle:
		# Fallback: search for BattleManager in children
		var bm = battle.find_node("BattleManager", true, false)
		if bm and bm.has_method("reset_positions"):
			bm.reset_positions()
			print("[TRAINING] Positions reset (via find_node)")

# 戦績リセット
func reset_match() -> void:
	p1_rounds_won = 0
	p2_rounds_won = 0
	current_round = 1

func reset_round() -> void:
	pass  # 各ラウンドのリセットはBattleManagerが担当

# 勝者確定
func has_match_winner() -> bool:
	return p1_rounds_won >= (round_format / 2 + 1) or p2_rounds_won >= (round_format / 2 + 1)

func get_match_winner() -> int:
	if p1_rounds_won >= (round_format / 2 + 1):
		return 0  # Player 1
	elif p2_rounds_won >= (round_format / 2 + 1):
		return 1  # Player 2
	return -1  # 未決定

# ラウンド勝利の記録
func add_round_win(player_idx: int) -> void:
	if player_idx == 0:
		p1_rounds_won += 1
	else:
		p2_rounds_won += 1
	current_round += 1

# ============================================================
# デバッグ用: 全キー入力動作確認テスト（1秒毎に位置ログ+SS）
# ============================================================

# ステート名マッピング
var STATE_NAMES = {
	0: "IDLE", 1: "WALK_FORWARD", 2: "WALK_BACKWARD",
	3: "CROUCH", 4: "CROUCH_WALK",
	5: "JUMP_UP", 6: "JUMP_FORWARD", 7: "JUMP_BACKWARD",
	8: "BLOCK_STAND", 9: "BLOCK_CROUCH", 10: "BLOCK_AIR",
	11: "HITSTUN_STAND", 12: "HITSTUN_CROUCH", 13: "HITSTUN_AIR",
	14: "KNOCKDOWN", 15: "GETUP",
	16: "ATTACK_LP", 17: "ATTACK_MP", 18: "ATTACK_HP",
	19: "ATTACK_LK", 20: "ATTACK_MK", 21: "ATTACK_HK",
	22: "THROW",
	23: "SPECIAL_1", 24: "SPECIAL_2", 25: "SPECIAL_3",
	26: "SUPER_ART",
	27: "DRIVE_IMPACT", 28: "DRIVE_PARRY", 29: "DRIVE_RUSH", 30: "DRIVE_REVERSAL",
	31: "VICTORY", 32: "DEFEATED"
}

func _log_fighter_state(fighter, tag: String) -> void:
	"""ファイターの状態をログ出力"""
	if not is_instance_valid(fighter):
		print("[STATE] %s: INVALID" % tag)
		return
	var state_name = STATE_NAMES.get(fighter.state, "UNKNOWN_%d" % fighter.state)
	var grounded = "GND" if fighter.is_grounded else "AIR"
	print("[STATE] %s | pos=(%.0f, %.0f) vel=(%.0f, %.0f) state=%s(%d) HP=%.0f meter=%.0f drive=%.1f %s" % [
		tag,
		fighter.global_position.x, fighter.global_position.y,
		fighter.velocity.x, fighter.velocity.y,
		state_name, fighter.state,
		fighter.health, fighter.meter, fighter.drive,
		grounded
	])

func run_debug_test() -> void:
	"""全キー入力確認用デバッグテスト: 1秒ごとにSS+位置ログ"""
	print("\n========================================")
	print("[DEBUG_TEST] Starting comprehensive debug test")
	print("[DEBUG_TEST] Mode: Fighters will auto-battle (CPU vs CPU)")
	print("========================================")

	# ---- Stage 1: CharacterSelect ----
	yield(get_tree().create_timer(0.5), "timeout")
	print("[DEBUG_TEST] Stage 1 -> CharacterSelect")
	var err = get_tree().change_scene("res://scenes/CharacterSelect.tscn")
	print("[DEBUG_TEST] change_scene result: ", err)
	yield(get_tree().create_timer(1.5), "timeout")
	_take_screenshot("01_charselect")

	var cs = get_tree().current_scene
	if cs and cs.has_method("_force_select_character"):
		# P1: キャラ0 (Kenjin) を選択 → 決定
		cs._force_select_character(0)
		yield(get_tree().create_timer(0.3), "timeout")
		_take_screenshot("02_p1_selected")
		cs._force_lock_p1()
		yield(get_tree().create_timer(0.5), "timeout")
		_take_screenshot("03_p1_locked")
		print("[DEBUG_TEST] P1 locked: ", cs.p1_locked, " ready:", cs.ready_to_start)
		
		# 対戦開始
		if cs.ready_to_start:
			print("[DEBUG_TEST] Starting battle...")
			cs._on_start_pressed()
		else:
			print("[DEBUG_TEST] ERROR: Not ready to start!")
			return

	# ---- Stage 2: Battle ----
	yield(get_tree().create_timer(1.5), "timeout")
	_take_screenshot("04_battle_start")
	
	# P1にもCPUコントローラーを追加（両方CPUで対戦させる）
	var all_fighters = get_tree().get_nodes_in_group("fighters")
	if all_fighters.size() >= 2:
		var p1_fighter = all_fighters[0]
		var p2_fighter = all_fighters[1]
		# P1をCPU制御に
		if not p1_fighter.is_cpu:
			p1_fighter.is_cpu = true
			var cpu_script = preload("res://scripts/CPUController.gd")
			var cpu = cpu_script.new()
			cpu.fighter = p1_fighter
			cpu.opponent = p2_fighter
			cpu.difficulty = Global.difficulty
			p1_fighter.cpu_controller = cpu
			p1_fighter.add_child(cpu)
			print("[DEBUG_TEST] Added CPU controller to P1")
		# P2もCPUであることを確認
		if not p2_fighter.is_cpu:
			p2_fighter.is_cpu = true
			var cpu_script = preload("res://scripts/CPUController.gd")
			var cpu = cpu_script.new()
			cpu.fighter = p2_fighter
			cpu.opponent = p1_fighter
			cpu.difficulty = Global.difficulty
			p2_fighter.cpu_controller = cpu
			p2_fighter.add_child(cpu)
			print("[DEBUG_TEST] Added CPU controller to P2")
	
	# 15秒間、1秒ごとにログ+SS
	for i in range(15):
		yield(get_tree().create_timer(1.0), "timeout")
		var cur_sec = i + 1
		
		# ファイター検索
		var fighters = get_tree().get_nodes_in_group("fighters")
		print("\n--- [DEBUG_TEST] t=%ds fighters=%d ---" % [cur_sec, fighters.size()])
		
		if fighters.size() >= 1:
			_fighter_interact_test(fighters[0], "P1")
		if fighters.size() >= 2:
			_fighter_interact_test(fighters[1], "P2")
		
		# ファイターがいない = 戦闘終了 or エラー
		if fighters.size() < 2:
			print("[DEBUG_TEST] WARNING: Only %d fighter(s) found!" % fighters.size())
		
		_take_screenshot("frame_%02d" % cur_sec)
		
		# スクリーンショット自動解析
		_analyze_screenshot(fighters)
		
		# 体力ログ
		if fighters.size() >= 2:
			print("[BATTLE] P1 HP=%.0f / P2 HP=%.0f / Diff=%.0f" % [
				fighters[0].health, fighters[1].health,
				fighters[0].health - fighters[1].health
			])
	
	# 最終フレームの詳細解析
	print("\n========================================")
	print("[ANALYSIS] Starting final screenshot analysis...")
	print("========================================")
	_analyze_screenshot_detailed()
	yield(get_tree().create_timer(2.0), "timeout")
	_take_screenshot("final")

	print("\n========================================")
	print("[DEBUG_TEST] Test complete! Check screenshots and logs above.")
	print("========================================")

func _analyze_screenshot(fighters: Array) -> void:
	"""スクリーンショットを自動解析：画面の特定領域に描画があるかチェック"""
	var viewport = get_viewport()
	if not viewport:
		return
	var image = viewport.get_texture().get_data()
	if not image:
		return
	image.flip_y()
	image.lock()
	
	var w = image.get_width()
	var h = image.get_height()
	
	# カメラ位置とズームを取得（シーンルートから）
	var cam = null
	var scene = get_tree().current_scene
	if scene:
		cam = scene.find_node("Camera2D", true, false)
	
	var cz = cam.zoom if cam else Vector2(1, 1)
	var cp = cam.global_position if cam else Vector2(0, 0)
	var half_w = w / 2.0
	var half_h = h / 2.0
	
	for i in range(fighters.size()):
		var f = fighters[i]
		if not is_instance_valid(f):
			continue
		var tag = "P1" if i == 0 else "P2"
		
		# 手動でワールド→スクリーン変換
		var sx = int((f.global_position.x - cp.x) * cz.x + half_w)
		var sy = int((f.global_position.y - cp.y) * cz.y + half_h)
		
		# ファイター周辺のピクセルをチェック
		var non_zero = 0
		var total_checked = 0
		var max_r = 0
		var max_g = 0
		var max_b = 0
		
		# ファイター位置を中心に50x50の範囲をチェック
		for dy in range(-25, 26, 2):
			for dx in range(-25, 26, 2):
				var px = sx + dx
				var py = sy + dy
				if px >= 0 and px < w and py >= 0 and py < h:
					var color = image.get_pixel(px, py)
					total_checked += 1
					if color.r > 0.05 or color.g > 0.05 or color.b > 0.05:
						non_zero += 1
						if color.r8 > max_r: max_r = color.r8
						if color.g8 > max_g: max_g = color.g8
						if color.b8 > max_b: max_b = color.b8
		
		if non_zero > 0:
			print("[ANALYSIS] %s world=%s → screen(%d,%d): %d/%d non-zero px, max RGB=(%d,%d,%d) - RENDERED!" % [
				tag, f.global_position, sx, sy, non_zero, total_checked, max_r, max_g, max_b])
		else:
			print("[ANALYSIS] %s world=%s → screen(%d,%d): ALL ZERO px out of %d - NOT RENDERED" % [
				tag, f.global_position, sx, sy, total_checked])
	
	image.unlock()

func _analyze_screenshot_detailed() -> void:
	"""最終フレームの詳細解析：画面全体のピクセル状態を調査"""
	var viewport = get_viewport()
	if not viewport:
		return
	var image = viewport.get_texture().get_data()
	if not image:
		return
	image.flip_y()
	image.lock()
	
	var w = image.get_width()
	var h = image.get_height()
	print("[ANALYSIS] Image size: %dx%d" % [w, h])
	
	# 画面中央の縦ラインをチェック
	var cx = w / 2
	print("[ANALYSIS] Vertical line at x=%d:" % cx)
	for y in range(0, h, 50):
		var color = image.get_pixel(cx, y)
		if color.r8 > 10 or color.g8 > 10 or color.b8 > 10:
			print("  y=%d: RGB(%d,%d,%d)" % [y, color.r8, color.g8, color.b8])
	
	# 非黒ピクセルの総数
	var total_non_black = 0
	for y in range(0, h, 10):
		for x in range(0, w, 10):
			var color = image.get_pixel(x, y)
			if color.r8 > 10 or color.g8 > 10 or color.b8 > 10:
				total_non_black += 1
	print("[ANALYSIS] Non-black pixels (sampled): %d" % total_non_black)
	
	# 左上・右上・左下・右下の50x50領域がゼロかチェック
	var regions = [
		["TL", 0, 0],
		["TR", w-50, 0],
		["BL", 0, h-50],
		["BR", w-50, h-50],
		["CENTER", cx-25, int(h/2)-25]
	]
	for region in regions:
		var label = region[0]
		var ox = region[1]
		var oy = region[2]
		var nz = 0
		for dy in range(0, 50, 5):
			for dx in range(0, 50, 5):
				var px = ox + dx
				var py = oy + dy
				if px >= 0 and px < w and py >= 0 and py < h:
					var color = image.get_pixel(px, py)
					if color.r8 > 10 or color.g8 > 10 or color.b8 > 10:
						nz += 1
		print("[ANALYSIS] Region %s (%d,%d): %d non-black pixels" % [label, ox, oy, nz])
	
	image.unlock()

func _fighter_interact_test(fighter, tag: String) -> void:
	"""ファイターの操作・状態確認（全キー相当の動作テスト）"""
	if not is_instance_valid(fighter):
		print("[TEST][%s] INVALID" % tag)
		return
	
	# 基本状態ログ
	_log_fighter_state(fighter, tag)
	
	# ファイターが持つメソッド一覧を確認
	var methods = fighter.get_method_list()
	var has_methods = {}
	for m in methods:
		has_methods[m.name] = true
	
	# 利用可能な操作メソッドをテスト
	var test_results = []
	
	# 向き
	if fighter.has_method("face_opponent"):
		if has_methods.get("get_opponent", false) or fighter.has_method("get_opponent"):
			fighter.face_opponent(fighter.get_opponent().global_position)
			test_results.append("face_opponent OK")
	
	# ジャンプ可能か判定（空中でなければ）
	if fighter.state < 5 or fighter.state > 7:  # 非ジャンプ状態
		test_results.append("can_jump")
	
	# 接地状態
	test_results.append("grounded=%s" % fighter.is_grounded)
	
	if test_results.size() > 0:
		print("[TEST][%s] %s" % [tag, " | ".join(test_results)])

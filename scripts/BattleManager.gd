extends Node
# ============================================================
# BattleManager.gd — 対戦管理
# ラウンド制、タイマー、勝敗判定、Fighter生成、UI接続
# Godot 3.6互換
# ============================================================

signal round_started(round_num)
signal round_ended(winner_index)
signal match_ended(winner_index)
signal time_updated(time_left)

var p1_fighter: KinematicBody2D = null
var p2_fighter: KinematicBody2D = null

var round_timer: float = 99.0
var is_round_active: bool = false
var is_match_over: bool = false
var round_count: int = 0
var max_rounds: int = 3

# 開始位置
var p1_start_pos: Vector2 = Vector2(-250, -45)
var p2_start_pos: Vector2 = Vector2(250, -45)

# 飛びものリスト
var projectiles: Array = []

# UI参照（コード内で検索）
var ui_layer = null
var p1_health_ui = null
var p2_health_ui = null
var p1_meter_ui = null
var p2_meter_ui = null
var p1_drive_ui = null
var p2_drive_ui = null
var round_display = null
var debug_overlay = null
var p1_combo_label = null
var p2_combo_label = null

var effects_node = null

# ポーズ管理
var pause_menu: Control = null
var was_paused_by_esc: bool = false

# 戦績統計用
var p1_total_damage: int = 0
var p2_total_damage: int = 0
var p1_last_move_name: String = ""
var p2_last_move_name: String = ""
var p1_max_combo: int = 0
var p2_max_combo: int = 0

# BGM動的変化用
var _bgm_tempo_up_active: bool = false

func _ready() -> void:
	print("[BATTLE] BattleManager._ready() called!")
	max_rounds = Global.round_format
	round_timer = Global.round_time
	
	# エフェクトノードを生成
	_init_effects()
	
	# カメラ情報確認
	var cam = get_node("../Camera2D")
	if cam:
		print("[BATTLE] Camera zoom=", cam.zoom, " pos=", cam.position, " current=", cam.current)
	else:
		print("[BATTLE] Camera NOT FOUND!")
	
	# UI要素を検索
	_find_ui_elements()
	
	# シグナル接続
	connect("round_ended", self, "_on_round_ended")
	
	# 自動スクリーンショット（対戦開始時）
	Global.auto_screenshot("03_battle", 2.0)
	
	# 自動で対戦開始（キャラ選択済みを想定）
	start_match(Global.player1_char_index, Global.player2_char_index, Global.game_mode)

func _init_effects() -> void:
	var effects_script = load("res://scripts/Effects.gd")
	if effects_script:
		effects_node = Node2D.new()
		effects_node.name = "Effects"
		effects_node.z_index = 100
		effects_node.set_script(effects_script)
		add_child(effects_node)

func _find_ui_elements() -> void:
	ui_layer = get_node("../UI")
	if not ui_layer:
		ui_layer = get_node("/root/BattleScene/UI")
	if not ui_layer:
		print("Warning: UI layer not found")
		return
	
	p1_health_ui = ui_layer.get_node("P1HealthBar")
	p2_health_ui = ui_layer.get_node("P2HealthBar")
	p1_meter_ui = ui_layer.get_node("P1SuperMeter")
	p2_meter_ui = ui_layer.get_node("P2SuperMeter")
	p1_drive_ui = ui_layer.get_node("P1DriveMeter")
	p2_drive_ui = ui_layer.get_node("P2DriveMeter")
	round_display = ui_layer.get_node("RoundDisplay")
	debug_overlay = ui_layer.get_node("DebugOverlay")
	p1_combo_label = ui_layer.get_node("ComboLabelP1")
	p2_combo_label = ui_layer.get_node("ComboLabelP2")

func start_match(p1_char: int, p2_char: int, mode: int) -> void:
	Global.reset_match()
	Global.reset_match_stats()
	Global.game_mode = mode
	p1_total_damage = 0
	p2_total_damage = 0
	p1_last_move_name = ""
	p2_last_move_name = ""
	Global.player1_char_index = p1_char
	Global.player2_char_index = p2_char
	
	# ファイター生成
	_spawn_fighters(p1_char, p2_char)
	
	# UI接続
	_connect_ui()
	
	# バトルBGM再生
	SoundManager.play_bgm("battle")
	
	# 第1ラウンド開始
	start_round()

func _spawn_fighters(p1_char: int, p2_char: int) -> void:
	# P1生成
	var p1_scene = preload("res://scenes/FighterScene.tscn")
	p1_fighter = p1_scene.instance()
	p1_fighter.player_index = 0
	p1_fighter.is_cpu = false
	p1_fighter.battle_manager = self
	p1_fighter.global_position = p1_start_pos
	p1_fighter.facing_right = true
	p1_fighter.scale = Vector2(2.5, 2.5)
	p1_fighter.load_character(p1_char)
	p1_fighter.add_to_group("fighters")
	add_child(p1_fighter)
	
	# P2生成
	p2_fighter = p1_scene.instance()
	p2_fighter.player_index = 1
	p2_fighter.battle_manager = self
	p2_fighter.global_position = p2_start_pos
	p2_fighter.facing_right = false
	p2_fighter.scale = Vector2(2.5, 2.5)
	p2_fighter.load_character(p2_char)
	p2_fighter.add_to_group("fighters")
	
	# CPU制御
	var is_cpu = (Global.game_mode == Global.GameMode.VS_CPU)
	p2_fighter.is_cpu = is_cpu
	if is_cpu:
		var cpu_script = preload("res://scripts/CPUController.gd")
		var cpu = cpu_script.new()
		cpu.fighter = p2_fighter
		cpu.opponent = p1_fighter
		cpu.difficulty = Global.difficulty
		p2_fighter.cpu_controller = cpu
		p2_fighter.add_child(cpu)
	
	add_child(p2_fighter)

func _connect_ui() -> void:
	if p1_health_ui and p1_health_ui.has_method("connect_fighter"):
		p1_health_ui.connect_fighter(p1_fighter)
	if p2_health_ui and p2_health_ui.has_method("connect_fighter"):
		p2_health_ui.connect_fighter(p2_fighter)
	
	if p1_meter_ui and p1_meter_ui.has_method("connect_fighter"):
		p1_meter_ui.connect_fighter(p1_fighter)
	if p2_meter_ui and p2_meter_ui.has_method("connect_fighter"):
		p2_meter_ui.connect_fighter(p2_fighter)
	
	if p1_drive_ui and p1_drive_ui.has_method("connect_fighter"):
		p1_drive_ui.connect_fighter(p1_fighter)
	if p2_drive_ui and p2_drive_ui.has_method("connect_fighter"):
		p2_drive_ui.connect_fighter(p2_fighter)
	
	if round_display and round_display.has_method("set_round"):
		round_display.set_round(1)
	
	# デバッグオーバーレイ接続
	if debug_overlay and debug_overlay.has_method("connect_fighters"):
		debug_overlay.connect_fighters(self)
	
	# ポーズメニュー初期化
	_init_pause_menu()
	
	# コンボカウンターと戦績統計を接続
	if p1_fighter:
		p1_fighter.connect("got_hit", self, "_on_p1_got_hit")
		p1_fighter.connect("state_changed", self, "_on_p1_state_changed")
		p1_fighter.connect("dealt_damage", self, "_on_p1_dealt_damage")
	if p2_fighter:
		p2_fighter.connect("got_hit", self, "_on_p2_got_hit")
		p2_fighter.connect("state_changed", self, "_on_p2_state_changed")
		p2_fighter.connect("dealt_damage", self, "_on_p2_dealt_damage")
	if p1_combo_label:
		p1_combo_label.text = ""
	if p2_combo_label:
		p2_combo_label.text = ""

func start_round() -> void:
	Global.current_round = Global.p1_rounds_won + Global.p2_rounds_won + 1
	is_round_active = true
	is_match_over = false
	round_timer = Global.round_time
	round_count += 1
	
	# Fighterリセットと位置初期化
	if p1_fighter and p2_fighter:
		p1_fighter.reset_round()
		p2_fighter.reset_round()
		p1_fighter.global_position = p1_start_pos
		p2_fighter.global_position = p2_start_pos
		p1_fighter.facing_right = true
		p2_fighter.facing_right = false
		p1_fighter.velocity = Vector2.ZERO
		p2_fighter.velocity = Vector2.ZERO
	
	# 飛びものクリア
	_clear_projectiles()
	
	# ラウンド表示更新
	if round_display:
		if round_display.has_method("set_round"):
			round_display.set_round(Global.current_round)
		if round_display.has_method("set_p1_wins"):
			round_display.set_p1_wins(Global.p1_rounds_won)
		if round_display.has_method("set_p2_wins"):
			round_display.set_p2_wins(Global.p2_rounds_won)
	
	emit_signal("round_started", Global.current_round)
	
	# ラウンド開始演出
	if round_display and round_display.has_method("show_round_announcement"):
		round_display.show_round_announcement(Global.current_round)
	
	# BGM: 最終ラウンド検出 → アレンジ切替
	var is_final_round = (Global.current_round == Global.max_rounds)
	SoundManager.set_bgm_final_round(is_final_round)
	
	# ラウンド開始時にテンポアップ状態リセット
	_bgm_tempo_up_active = false
	
	# ラウンド開始効果音
	SoundManager.play_se("round_start")
	
	# カウントディレイ（簡易）
	yield(get_tree().create_timer(1.0), "timeout")
	
	# FIGHT! 表示
	if round_display and round_display.has_method("show_fight_announcement"):
		round_display.show_fight_announcement()
	
	yield(get_tree().create_timer(0.8), "timeout")

func _process(delta: float) -> void:
	# トレーニングモード: 体力・ゲージ自動回復
	if Global.training_mode and p1_fighter and p2_fighter:
		p1_fighter.health = p1_fighter.max_health
		p2_fighter.health = p2_fighter.max_health
		p1_fighter.meter = p1_fighter.max_meter
		p2_fighter.meter = p2_fighter.max_meter
		p1_fighter.drive = 6.0
		p2_fighter.drive = 6.0
	
	# トレーニングモード中はタイマー停止
	if Global.training_mode:
		round_timer = Global.round_time
	
	# トレーニングモード: ガードモード（P2自動ガード）
	if Global.training_mode and Global.training_guard_mode > 0:
		if p1_fighter and p2_fighter and is_instance_valid(p1_fighter) and is_instance_valid(p2_fighter):
			var dist = abs(p1_fighter.global_position.x - p2_fighter.global_position.x)
			# 攻撃状態一覧: ATTACK_LP~HK(16-21), SPECIAL_1~3(23-25), SUPER_ART(26), DRIVE_IMPACT(27)
			var is_p1_attacking = p1_fighter.state in [16, 17, 18, 19, 20, 21, 23, 24, 25, 26, 27]
			# P2が割り込み可能な状態のみガードを強制
			var p2_can_block = p2_fighter.state in [0, 1, 2, 3, 4]  # IDLE, WALK_FORWARD, WALK_BACKWARD, CROUCH, CROUCH_WALK
			if dist < 120 and is_p1_attacking and p2_can_block:
				if Global.training_guard_mode == 1:
					p2_fighter.change_state(p2_fighter.State.BLOCK_STAND)
				elif Global.training_guard_mode == 2:
					p2_fighter.change_state(p2_fighter.State.BLOCK_CROUCH)
	
	# トレーニングモード: HUDオーバーレイ管理
	if Global.training_mode:
		if not has_node("TrainingHUD"):
			_create_training_hud()
	else:
		if has_node("TrainingHUD"):
			get_node("TrainingHUD").queue_free()
	
	# HUD更新（トレーニングモード中は毎フレーム）
	if Global.training_mode and has_node("TrainingHUD"):
		var hud = get_node("TrainingHUD")
		var mode_names = ["OFF", "STAND BLOCK", "CROUCH BLOCK"]
		hud.get_node("InfoLabel").text = str(
			"TRAINING MODE\n",
			"Guard: ", mode_names[Global.training_guard_mode], "\n",
			"[F9: Reset] [F10: Guard] [F11: Exit]"
		)
	
	if not is_round_active or is_match_over:
		return
	
	# ラウンドタイマー
	round_timer -= delta
	if round_timer <= 0:
		round_timer = 0
		_time_up()
	
	# BGM: 残り10秒でテンポアップ
	var is_tempo_up = (round_timer <= 10.0 and round_timer > 0)
	if is_tempo_up != _bgm_tempo_up_active:
		_bgm_tempo_up_active = is_tempo_up
		SoundManager.set_bgm_tempo_up(is_tempo_up)
	
	# タイマーUI更新
	if round_display and round_display.has_method("set_timer"):
		round_display.set_timer(round_timer)
	
	# 勝敗判定
	_check_ko()
	
	# 飛びもの更新
	_update_projectiles(delta)
	
	# ゲームオーバーチェック
	if not is_instance_valid(p1_fighter) or not is_instance_valid(p2_fighter):
		return
	
	# 棒人間位置ログ（毎フレーム）
	if p1_fighter and p2_fighter:
		var floor_y = 700
		var cam = get_node("../Camera2D")
		var cz = cam.zoom if cam else Vector2(1,1)
		var cp = cam.global_position if cam else Vector2(0,0)
		var p1_sy = (p1_fighter.global_position.y - cp.y) * cz.y + 540
		var p2_sy = (p2_fighter.global_position.y - cp.y) * cz.y + 540
		var fl_sy = (floor_y - cp.y) * cz.y + 540
		print("[POS] P1=(%.0f,%.0f)→screenY=%.0f  P2=(%.0f,%.0f)→screenY=%.0f  floorY=%d→screenY=%.0f  cam=(%.0f,%.0f) zoom=(%.2f,%.2f)" % [
			p1_fighter.global_position.x, p1_fighter.global_position.y, p1_sy,
			p2_fighter.global_position.x, p2_fighter.global_position.y, p2_sy,
			floor_y, fl_sy,
			cp.x, cp.y, cz.x, cz.y
		])

func _check_ko() -> void:
	if Global.training_mode:
		return
	if not p1_fighter or not p2_fighter:
		return
	
	if p1_fighter.health <= 0:
		_end_round(1)  # P2勝ち
	elif p2_fighter.health <= 0:
		_end_round(0)  # P1勝ち

func _time_up() -> void:
	if not p1_fighter or not p2_fighter:
		return
	
	# タイムアップ時は体力多い方が勝ち
	if p1_fighter.health > p2_fighter.health:
		_end_round(0)
	elif p2_fighter.health > p1_fighter.health:
		_end_round(1)
	else:
		# 引き分け
		_end_round(-1)

func _end_round(winner: int) -> void:
	if not is_round_active:
		return
	is_round_active = false
	
	emit_signal("round_ended", winner)
	
	if winner >= 0:
		Global.add_round_win(winner)
		_show_winner_effect(winner)
		SoundManager.play_se("ko")
		
		# 戦績統計を記録
		if winner == 0:
			Global.update_match_stats(0, p1_fighter.combo_count if p1_fighter else 0, p1_total_damage, p1_last_move_name)
			Global.update_match_stats(1, p2_fighter.combo_count if p2_fighter else 0, p2_total_damage, "")
		elif winner == 1:
			Global.update_match_stats(0, p1_fighter.combo_count if p1_fighter else 0, p1_total_damage, "")
			Global.update_match_stats(1, p2_fighter.combo_count if p2_fighter else 0, p2_total_damage, p2_last_move_name)
		
		# KOエフェクト
		if effects_node and effects_node.has_method("spawn_effect"):
			var loser = p2_fighter if winner == 0 else p1_fighter
			if loser and is_instance_valid(loser):
				effects_node.call("spawn_effect", 14, loser.global_position, Color(1, 1, 1), 1.5)
		
		# KO表示
		if round_display and round_display.has_method("show_ko_announcement"):
			round_display.show_ko_announcement()
	
	# マッチ終了判定
	if Global.has_match_winner():
		is_match_over = true
		var match_winner = Global.get_match_winner()
		emit_signal("match_ended", match_winner)
		SoundManager.stop_bgm(1.0)
		yield(get_tree().create_timer(2.0), "timeout")
		SoundManager.play_se("round_end")
		yield(get_tree().create_timer(1.0), "timeout")
		# リザルト画面へ
		get_tree().change_scene("res://scenes/ResultScreen.tscn")
	else:
		# 次のラウンドへ
		SoundManager.play_se("round_end")
		yield(get_tree().create_timer(2.0), "timeout")
		start_round()

func _show_winner_effect(winner: int) -> void:
	var fighter = p1_fighter if winner == 0 else p2_fighter
	if fighter and is_instance_valid(fighter):
		fighter.change_state(fighter.State.VICTORY)
	var loser = p2_fighter if winner == 0 else p1_fighter
	if loser and is_instance_valid(loser):
		loser.change_state(loser.State.DEFEATED)

func _on_round_ended(winner: int) -> void:
	# ラウンド終了処理
	pass

# ---- 飛びもの管理 ----
func spawn_projectile(owner_fighter, sp_data: Dictionary, direction: int) -> void:
	var proj = preload("res://scripts/Projectile.gd").new()
	proj.owner_fighter = owner_fighter
	proj.damage = sp_data.get("damage", 100)
	proj.speed = 400 * direction
	proj.direction = direction
	proj.hitstun = sp_data.get("hitstun", 20)
	proj.knockback = sp_data.get("knockback", 100)
	proj.global_position = owner_fighter.global_position + Vector2(30 * direction, -20)
	add_child(proj)
	projectiles.append(proj)

func _update_projectiles(delta: float) -> void:
	var to_remove = []
	for proj in projectiles:
		if not is_instance_valid(proj):
			to_remove.append(proj)
			continue
		proj.update_projectile(delta, self)
		if abs(proj.global_position.x) > 800:
			to_remove.append(proj)
		# ヒットチェック
		var target = p2_fighter if proj.owner_fighter == p1_fighter else p1_fighter
		if target and is_instance_valid(target) and proj.check_hit(target):
			to_remove.append(proj)
	
	for proj in to_remove:
		if is_instance_valid(proj):
			proj.queue_free()
		projectiles.erase(proj)

func _clear_projectiles() -> void:
	for proj in projectiles:
		if is_instance_valid(proj):
			proj.queue_free()
	projectiles.clear()

# ---- トレーニングHUD ----
func _create_training_hud() -> void:
	var hud = CanvasLayer.new()
	hud.name = "TrainingHUD"
	hud.layer = 128  # 最前面
	
	var label = Label.new()
	label.name = "InfoLabel"
	label.text = "TRAINING MODE"
	label.add_color_override("font_color", Color(1, 1, 0))
	
	# 画面下部に配置（アンカーで制御）
	label.anchor_left = 0.0
	label.anchor_right = 1.0
	label.anchor_top = 0.85
	label.anchor_bottom = 1.0
	label.align = Label.ALIGN_CENTER
	label.valign = Label.VALIGN_CENTER
	
	# フォントサイズ設定（DynamicFont / Godot 3.6互換）
	var font = DynamicFont.new()
	var font_data = load("res://fonts/Lato-Medium.ttf")
	if font_data:
		font.font_data = font_data
		font.size = 18
		label.add_font_override("font", font)
	
	hud.add_child(label)
	add_child(hud)

# ---- ポーズ管理 ----
func _init_pause_menu() -> void:
	# UIレイヤーにPauseMenuを追加
	var pause_script = preload("res://scripts/PauseMenu.gd")
	if pause_script:
		pause_menu = Control.new()
		pause_menu.name = "PauseMenu"
		pause_menu.set_script(pause_script)
		pause_menu.anchor_left = 0.0
		pause_menu.anchor_right = 1.0
		pause_menu.anchor_top = 0.0
		pause_menu.anchor_bottom = 1.0
		pause_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
		
		# VBoxContainerを追加（メニュー項目表示用）
		var vbox = VBoxContainer.new()
		vbox.name = "VBoxContainer"
		vbox.anchor_left = 0.0
		vbox.anchor_right = 1.0
		vbox.anchor_top = 0.0
		vbox.anchor_bottom = 1.0
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pause_menu.add_child(vbox)
		
		# メニュー項目（非表示テキスト）
		var labels = ["ResumeBtn", "SoundBtn", "RetireBtn", "QuitBtn"]
		for lbl_name in labels:
			var lbl = Label.new()
			lbl.name = lbl_name
			lbl.text = ""
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vbox.add_child(lbl)
		
		if ui_layer:
			ui_layer.add_child(pause_menu)
		
		# シグナル接続
		pause_menu.connect("resume_game", self, "_on_pause_resume")
		pause_menu.connect("retire_to_menu", self, "_on_pause_retire")

func toggle_pause() -> void:
	if not is_instance_valid(pause_menu):
		return
	if not is_round_active and not Global.is_paused:
		return  # ラウンド未開始時はポーズ不可
	
	if Global.is_paused:
		_resume_game()
	else:
		_pause_game()

func _pause_game() -> void:
	if Global.training_mode:
		return  # トレーニングモードではポーズしない
	Global.is_paused = true
	get_tree().paused = true
	pause_menu.show_pause()

func _resume_game() -> void:
	Global.is_paused = false
	get_tree().paused = false
	if is_instance_valid(pause_menu):
		pause_menu._hide_pause()

func _on_pause_resume() -> void:
	_resume_game()

func _on_pause_retire() -> void:
	_resume_game()  # ポーズ解除してから遷移（PauseMenu側でchange_scene実行）
	# PauseMenu.gd 内の _retire() でシーン遷移実行

# ---- ユーティリティ ----
func get_opponent(fighter) -> Node:
	if fighter == p1_fighter:
		return p2_fighter
	elif fighter == p2_fighter:
		return p1_fighter
	return null

func reset_positions() -> void:
	if p1_fighter:
		p1_fighter.global_position = p1_start_pos
		p1_fighter.facing_right = true
		p1_fighter.velocity = Vector2.ZERO
	if p2_fighter:
		p2_fighter.global_position = p2_start_pos
		p2_fighter.facing_right = false

# ---- コンボカウンター表示 ----
func _on_p1_got_hit(attacker, damage: int) -> void:
	# P1が攻撃を受けた = P2のコンボ表示 + P2のdamage統計
	_update_combo_display(p1_combo_label, p1_fighter)

func _on_p2_got_hit(attacker, damage: int) -> void:
	# P2が攻撃を受けた = P1のコンボ表示 + P1のdamage統計
	_update_combo_display(p2_combo_label, p2_fighter)

func _on_p1_dealt_damage(target, damage: int, move_name: String) -> void:
	# P1がダメージを与えた
	p1_total_damage += damage
	if move_name != "":
		p1_last_move_name = move_name

func _on_p2_dealt_damage(target, damage: int, move_name: String) -> void:
	# P2がダメージを与えた
	p2_total_damage += damage
	if move_name != "":
		p2_last_move_name = move_name

func _on_p1_state_changed(new_state) -> void:
	# P1の状態変化でコンボリセット検出
	if new_state == p1_fighter.State.IDLE:
		if p1_combo_label:
			p1_combo_label.text = ""
	if new_state == p1_fighter.State.KNOCKDOWN or new_state == p1_fighter.State.GETUP:
		if p1_combo_label:
			p1_combo_label.text = ""

func _on_p2_state_changed(new_state) -> void:
	# P2の状態変化でコンボリセット検出
	if new_state == p2_fighter.State.IDLE:
		if p2_combo_label:
			p2_combo_label.text = ""
	if new_state == p2_fighter.State.KNOCKDOWN or new_state == p2_fighter.State.GETUP:
		if p2_combo_label:
			p2_combo_label.text = ""

func _update_combo_display(label: Label, fighter) -> void:
	if not label or not fighter:
		return
	if fighter.combo_count <= 1:
		label.text = ""
	else:
		label.text = str(fighter.combo_count) + " HITS!"
		# コンボ数に応じて色変化
		if fighter.combo_count >= 10:
			label.add_color_override("font_color", Color(1, 0.2, 0.2))
		elif fighter.combo_count >= 5:
			label.add_color_override("font_color", Color(1, 0.8, 0))
		else:
			label.add_color_override("font_color", Color(1, 1, 1))
		# 適宜スケールアップ
		var scale = 1.0 + min(fighter.combo_count * 0.05, 0.5)
		label.rect_scale = Vector2(scale, scale)

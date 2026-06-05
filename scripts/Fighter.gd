extends KinematicBody2D
# ============================================================
# Fighter.gd — ファイター基底クラス
# 移動、攻撃、防御、ステートマシン、ダメージ処理
# ============================================================

# ---- シグナル ----
signal health_changed(new_health, max_health)
signal meter_changed(new_meter, max_meter)
signal drive_changed(new_drive, max_drive)
signal state_changed(new_state)
signal hit_connected(attack_data)
signal got_hit(attacker, damage)
signal dealt_damage(target, damage, move_name)
signal round_won()

# ---- 定数 ----
enum State {
	IDLE, WALK_FORWARD, WALK_BACKWARD,
	CROUCH, CROUCH_WALK,
	JUMP_UP, JUMP_FORWARD, JUMP_BACKWARD,
	BLOCK_STAND, BLOCK_CROUCH, BLOCK_AIR,
	HITSTUN_STAND, HITSTUN_CROUCH, HITSTUN_AIR,
	KNOCKDOWN, GETUP,
	ATTACK_LP, ATTACK_MP, ATTACK_HP,
	ATTACK_LK, ATTACK_MK, ATTACK_HK,
	THROW,
	SPECIAL_1, SPECIAL_2, SPECIAL_3,
	SUPER_ART,
	DRIVE_IMPACT, DRIVE_PARRY, DRIVE_RUSH, DRIVE_REVERSAL,
	VICTORY, DEFEATED
}

enum AttackLevel { LIGHT = 0, MEDIUM = 1, HEAVY = 2, SPECIAL = 3, SUPER = 4 }

# ---- 公開変数 ----
var player_index: int = 0  # 0=P1, 1=P2
var is_cpu: bool = false
var cpu_controller = null

# ステータス
var health: float = 1000.0
var max_health: float = 1000.0
var stun: float = 0.0
var max_stun: float = 500.0
var meter: float = 0.0       # スーパーゲージ (0-300)
var max_meter: float = 300.0
var drive: float = 6.0       # ドライブゲージ (0-6)
var max_drive: float = 6.0

# ステータス補正用ベース値
var base_speed: float = 100.0
var base_attack: float = 100.0
var base_defense: float = 100.0
var base_jump: float = 100.0
var base_reach: float = 100.0

# 移動パラメータ
var ground_speed: float = 250.0
var air_speed: float = 200.0
var jump_velocity: float = -500.0
var gravity: float = 1500.0
var walk_speed: float = 200.0

# 位置
var facing_right: bool = true
var velocity: Vector2 = Vector2.ZERO
var is_grounded: bool = true

# 攻撃状態
var current_attack: Dictionary = {}
var attack_cooldown: float = 0.0
var combo_count: int = 0
var hitstop_timer: int = 0  # ヒットストップ残りフレーム数 (int)
var hit_stun_timer: float = 0.0
var block_stun_timer: float = 0.0
var invincible_timer: float = 0.0
var armor_timer: float = 0.0
var armor_hits: int = 0
var max_armor_hits: int = 1

# コンボシステム
var cancel_window_active: bool = false
var super_cancel_allowed: bool = false  # 特殊/スーパーからのキャンセル許可
var current_attack_level: int = -1
var juggle_count: int = 0
var juggle_gravity: float = 800.0
var combo_timer: float = 0.0
var max_juggle: int = 4  # 最大空中追撃回数

# ドライブブレイク
var drive_break_active: bool = false
var drive_break_timer: float = 0.0

# ドライブ状態
var drive_impact_active: bool = false
var drive_parry_active: bool = false
var drive_rush_active: bool = false
var drive_parry_counter: float = 0.0

# 状態管理
var state: int = State.IDLE
var prev_state: int = State.IDLE
var state_timer: float = 0.0
var state_frame: int = 0  # フレームカウンタ（60fps基準）
var state_locked: bool = false  # 割り込み禁止
var hit_connect_this_frame: bool = false

# 入力バッファ
var input_buffer: Array = []  # 直近の入力履歴
var motion_buffer: Array = []  # 方向入力履歴 (最大8)

var buffer_max_size: int = 8
var input_locked_until: float = 0.0

# 投げ同時押しタイマー（8F以内のLP+LK同時押し検出用）
var _throw_timer: Dictionary = {}

# ネガティブエッジ: 前フレームのボタン状態
var _prev_buttons: Dictionary = {}

# 参照
var visual_node = null
var hurtbox: Area2D = null
var hitbox: Area2D = null
var battle_manager = null
var char_data: Dictionary = {}

# ---- ノードツリー準備 ----
func _ready() -> void:
	# ヒットボックスとハートボックスを設定
	_setup_collision()
	
	# ビジュアル表示ノード
	visual_node = $Visual
	if not visual_node:
		visual_node = Node2D.new()
		visual_node.name = "Visual"
		add_child(visual_node)
	
	# キャラクターデータ読み込み
	var cd = CharacterData
	char_data = cd.get_character(0)  # デフォルト
	
	# ヒット検出シグナル接続
	if hurtbox:
		var err = hurtbox.connect("area_entered", self, "_on_hurtbox_entered")
		if err != OK:
			print("Failed to connect hurtbox signal: ", err)
	
	# 初期状態
	change_state(State.IDLE)

func _setup_collision() -> void:
	# ハートボックス (被ダメ判定)
	hurtbox = $Hurtbox
	if not hurtbox:
		hurtbox = Area2D.new()
		hurtbox.name = "Hurtbox"
		add_child(hurtbox)
		var shape = CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.extents = Vector2(18, 40)
		hurtbox.add_child(shape)
		hurtbox.collision_layer = 0
		hurtbox.collision_mask = 2  # Layer 2 = hitboxes
	
	# ヒットボックス (攻撃判定)
	hitbox = $Hitbox
	if not hitbox:
		hitbox = Area2D.new()
		hitbox.name = "Hitbox"
		add_child(hitbox)
		var shape = CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.extents = Vector2(20, 30)
		hitbox.add_child(shape)
		hitbox.collision_layer = 2
		hitbox.collision_mask = 0
		hitbox.monitoring = false  # 攻撃時のみON

# ---- キャラクターデータ適用 ----
func load_character(char_index: int) -> void:
	char_data = CharacterData.get_character(char_index)
	
	# ステータス適用
	var stats = char_data["stats"]
	max_health = stats["hp"]
	health = max_health
	base_speed = stats["speed"]
	base_attack = stats["attack"]
	base_defense = stats["defense"]
	base_jump = stats["jump"]
	base_reach = stats["reach"]
	
	# 移動速度計算 (ステータス反映)
	walk_speed = 150.0 + (base_speed - 100.0) * 1.5
	jump_velocity = -450.0 - (base_jump - 100.0) * 1.5
	gravity = 1500.0 - (base_jump - 100.0) * 3.0
	
	# シグナルでUI更新
	emit_signal("health_changed", health, max_health)
	emit_signal("meter_changed", meter, max_meter)
	emit_signal("drive_changed", drive, max_drive)

# ---- フレーム更新 ----
func _process(delta: float) -> void:
	if Global.is_paused:
		return
	
	# ヒットストップ: 両者停止
	if hitstop_timer > 0:
		hitstop_timer -= 1
		return  # 全ての処理をスキップ
	
	state_timer += delta
	state_frame += 1  # フレームカウンタ
	
	# タイマー更新
	if hit_stun_timer > 0:
		hit_stun_timer -= delta
		if hit_stun_timer <= 0 and state in [State.HITSTUN_STAND, State.HITSTUN_CROUCH, State.HITSTUN_AIR]:
			change_state(State.IDLE)
	
	# コンボタイマー
	if combo_timer > 0:
		combo_timer -= delta
		if combo_timer <= 0:
			combo_count = 0
			juggle_count = 0
			juggle_gravity = 800.0
	
	if block_stun_timer > 0:
		block_stun_timer -= delta
	
	if invincible_timer > 0:
		invincible_timer -= delta
	
	# ドライブ自然回復（ブレイク中は回復しない）
	if not drive_parry_active and drive < max_drive and not drive_break_active:
		drive = min(max_drive, drive + delta * 0.1)
		emit_signal("drive_changed", drive, max_drive)
	
	# ドライブブレイクタイマー
	if drive_break_active:
		drive_break_timer -= delta
		if drive_break_timer <= 0:
			drive_break_active = false
			drive_break_timer = 0.0
			print("[DRIVE] Break recovered")
	
	# 入力処理（キャンセルwindow中またはスーパーキャンセル許可時も有効）
	if not state_locked or cancel_window_active or super_cancel_allowed:
		_process_input()
	
	# 状態更新
	_update_state(delta)
	
	# アニメーション更新
	_update_visual(delta)

func _physics_process(delta: float) -> void:
	# ヒットストップ中は物理演算も停止
	if hitstop_timer > 0:
		return
	
	# 重力
	if not is_grounded:
		velocity.y += gravity * delta
	
	# 移動実行
	velocity = move_and_slide(velocity, Vector2.UP)
	
	# 接地判定
	var was_grounded = is_grounded
	is_grounded = is_on_floor()
	
	# 着地処理
	if not was_grounded and is_grounded:
		if state in [State.HITSTUN_AIR]:
			change_state(State.KNOCKDOWN)
		elif state in [State.JUMP_UP, State.JUMP_FORWARD, State.JUMP_BACKWARD]:
			change_state(State.IDLE)

# ---- 入力処理 ----
func _process_input() -> void:
	if is_cpu and cpu_controller:
		var input_dir = cpu_controller.get_direction()
		var buttons = cpu_controller.get_buttons()
		_handle_directional_input(input_dir)
		for btn in buttons:
			_handle_button(btn)
		return
	
	# Player Input
	var prefix = "p1_" if player_index == 0 else "p2_"
	
	# 方向入力（常時モーションバッファを更新）
	var dir = Vector2.ZERO
	if Input.is_action_pressed(prefix + "left"):
		dir.x -= 1
	if Input.is_action_pressed(prefix + "right"):
		dir.x += 1
	if Input.is_action_pressed(prefix + "up"):
		dir.y -= 1
	if Input.is_action_pressed(prefix + "down"):
		dir.y += 1
	
	# モーションバッファは常に更新（コマンド入力検出のため）
	var dir_name = _dir_to_name(dir)
	motion_buffer.append(dir_name)
	if motion_buffer.size() > buffer_max_size:
		motion_buffer.pop_front()
	
	# state_locked時は移動・攻撃処理をスキップ（モーション入力のみ記録）
	if state_locked and not cancel_window_active and not super_cancel_allowed:
		return
	
	_handle_directional_movement(dir)
	
	# ---- ドライブシステム入力 (通常攻撃より優先) ----
	var drive_action_used = false
	
	# Drive Impact (HP+HK同時押し)
	if Input.is_action_just_pressed(prefix + "hp") and Input.is_action_pressed(prefix + "hk"):
		_handle_drive_input("drive_impact")
		drive_action_used = true
	elif Input.is_action_just_pressed(prefix + "hk") and Input.is_action_pressed(prefix + "hp"):
		_handle_drive_input("drive_impact")
		drive_action_used = true
	
	# Drive Parry (MP+MK同時押し)
	if not drive_action_used:
		if Input.is_action_just_pressed(prefix + "mp") and Input.is_action_pressed(prefix + "mk"):
			_handle_drive_input("drive_parry")
			drive_action_used = true
		elif Input.is_action_just_pressed(prefix + "mk") and Input.is_action_pressed(prefix + "mp"):
			_handle_drive_input("drive_parry")
			drive_action_used = true
	
	# Drive Parry 解除 (MPかMKを離した)
	if drive_parry_active and state == State.DRIVE_PARRY:
		if Input.is_action_just_released(prefix + "mp") or Input.is_action_just_released(prefix + "mk"):
			if not Input.is_action_pressed(prefix + "mp") or not Input.is_action_pressed(prefix + "mk"):
				deactivate_drive_parry()
	
	# Drive Reversal (被ガード/被ヒット中に前+HP+HK)
	if (block_stun_timer > 0 or hit_stun_timer > 0) and not state_locked:
		var forward_held = (facing_right and Input.is_action_pressed(prefix + "right")) or (not facing_right and Input.is_action_pressed(prefix + "left"))
		var hp_just_pressed = Input.is_action_just_pressed(prefix + "hp")
		var hk_held = Input.is_action_pressed(prefix + "hk")
		if forward_held and hp_just_pressed and hk_held:
			_handle_drive_input("drive_reversal")
			drive_action_used = true
		elif forward_held and Input.is_action_just_pressed(prefix + "hk") and Input.is_action_pressed(prefix + "hp"):
			_handle_drive_input("drive_reversal")
			drive_action_used = true
	
	# Drive Rush (パーリー中に前進方向ダッシュ)
	if drive_parry_active and state == State.DRIVE_PARRY:
		var forward_key = prefix + "right" if facing_right else prefix + "left"
		if Input.is_action_just_pressed(forward_key):
			_handle_drive_input("drive_rush")
	
	# キャンセルDR (キャンセルwindow中にMP+MKで発動)
	if cancel_window_active and not drive_parry_active:
		if Input.is_action_just_pressed(prefix + "mp") and Input.is_action_pressed(prefix + "mk"):
			_handle_drive_input("drive_rush")
			drive_action_used = true
		elif Input.is_action_just_pressed(prefix + "mk") and Input.is_action_pressed(prefix + "mp"):
			_handle_drive_input("drive_rush")
			drive_action_used = true
	
	# ---- 通常攻撃ボタン (ドライブアクション未使用時のみ) ----
	if not drive_action_used:
		if Input.is_action_just_pressed(prefix + "lp"):
			_handle_button("lp")
		if Input.is_action_just_pressed(prefix + "mp"):
			_handle_button("mp")
		if Input.is_action_just_pressed(prefix + "hp"):
			_handle_button("hp")
		if Input.is_action_just_pressed(prefix + "lk"):
			_handle_button("lk")
		if Input.is_action_just_pressed(prefix + "mk"):
			_handle_button("mk")
		if Input.is_action_just_pressed(prefix + "hk"):
			_handle_button("hk")
	
	# ---- ネガティブエッジ: ボタン離しで特殊技/超必殺技を再判定 ----
	if not drive_action_used and not state_locked:
		for btn in ["lp", "mp", "hp", "lk", "mk", "hk"]:
			if Input.is_action_just_released(prefix + btn):
				_handle_button_release(btn)

func _handle_directional_input(dir: Vector2) -> void:
	# CPU用: モーションバッファ更新 + 移動
	var dir_name = _dir_to_name(dir)
	motion_buffer.append(dir_name)
	if motion_buffer.size() > buffer_max_size:
		motion_buffer.pop_front()
	_handle_directional_movement(dir)

func _handle_directional_movement(dir: Vector2) -> void:
	# 移動処理 (状態に応じて) - モーション更新なし
	match state:
		State.IDLE:
			if dir.x != 0:
				_facing_check(dir.x)
				change_state(State.WALK_FORWARD if dir.x > 0 == facing_right else State.WALK_BACKWARD)
			elif dir.y > 0:
				change_state(State.CROUCH)
			elif dir.y < 0:
				change_state(State.JUMP_UP)
		State.WALK_FORWARD, State.WALK_BACKWARD:
			if dir.x == 0:
				change_state(State.IDLE)
			elif dir.y > 0:
				change_state(State.CROUCH)
			elif dir.y < 0:
				change_state(State.JUMP_UP)
			else:
				_facing_check(dir.x)
		State.CROUCH:
			if dir.y >= 0:
				if dir.x != 0:
					_facing_check(dir.x)
					change_state(State.WALK_FORWARD if dir.x > 0 == facing_right else State.WALK_BACKWARD)
				else:
					change_state(State.IDLE)
		State.JUMP_UP:
			if dir.x != 0:
				change_state(State.JUMP_FORWARD if dir.x > 0 == facing_right else State.JUMP_BACKWARD)
			if is_grounded:
				change_state(State.IDLE)

func _handle_button(button: String) -> void:
	# ---- 投げ: 同時押しタイマー方式（8F以内のLP+LK） ----
	if button in ["lp", "lk"]:
		if _throw_timer.has("button") and _throw_timer.button != button and state_frame - _throw_timer.frame <= 8:
			# LP+LK or LK+LP が8F以内に成立
			_throw_timer = {}
			_try_throw()
			return
		else:
			# 最初のボタンとして記録
			_throw_timer = {"button": button, "frame": state_frame}
			# タイマー起動後も通常攻撃として処理（投げ不成立時用）
	
	# スーパーアートチェック
	if _check_super_art(button):
		return
	
	# 特殊技チェック
	if _check_special_moves(button):
		return
	
	# 通常攻撃
	_try_normal_attack(button)

func _handle_button_release(button: String) -> void:
	# ネガティブエッジ: ボタン離し時にモーション＋ボタンで特殊技/超必殺技を判定
	# これにより「モーションを先に入力→ボタンを離す」で技が出せる
	if not _can_attack() and not cancel_window_active and not super_cancel_allowed:
		return
	
	# 超必殺技チェック
	if _check_super_art(button):
		return
	
	# 特殊技チェック
	if _check_special_moves(button):
		return
	# 通常技にはネガティブエッジを適用しない

func _handle_drive_input(action: String) -> void:
	match action:
		"drive_impact":
			activate_drive_impact()
		"drive_parry":
			activate_drive_parry()
		"drive_rush":
			activate_drive_rush()
		"drive_reversal":
			activate_drive_reversal()

func _try_throw() -> void:
	if state in [State.IDLE, State.WALK_FORWARD] and _is_facing_opponent_near():
		change_state(State.THROW)
		_execute_attack("throw", {"damage": 120, "hitstun": 30, "knockback": 100, "type": "throw", "startup": 3, "active": 3, "recovery": 15})

func _is_facing_opponent_near() -> bool:
	if not battle_manager:
		return false
	var opponent = battle_manager.get_opponent(self)
	if not opponent:
		return false
	var dist = abs(opponent.global_position.x - global_position.x)
	return dist < 50

func _check_super_art(button: String) -> bool:
	var super_data = char_data.get("super_art", {})
	if super_data.empty():
		return false
	var input_pattern = super_data.get("input", "")
	if input_pattern.empty():
		return false
	if _check_motion_input(input_pattern, button):
		_execute_super()
		return true
	return false

func _check_special_moves(button: String) -> bool:
	# 特殊技のコマンドチェック
	var specials = char_data.get("special_moves", [])
	for i in range(specials.size()):
		var sp = specials[i]
		if _check_motion_input(sp["input"], button):
			_execute_special(i)
			return true
	return false

# ---- 特殊コマンド入力検出 ----
func _check_motion_input(pattern: String, button: String) -> bool:
	# モーションバッファからパターンを検出
	# 方向名はすべて相対方向（forward/back）で統一
	var buf = motion_buffer.duplicate()
	var buf_str = PoolStringArray(buf).join(" ")
	
	match pattern:
		"QCF":  # 236: 下→前
			return _match_sequence(buf, ["down", "down_forward", "forward"]) or _match_sequence(buf, ["down", "forward"])
		"QCB":  # 214: 下→後
			return _match_sequence(buf, ["down", "down_back", "back"]) or _match_sequence(buf, ["down", "back"])
		"DP":   # 623: 前→下→前下
			return _match_sequence(buf, ["forward", "down", "down_forward"])
		"HCF":  # 41236: 後→下→前
			return _match_sequence(buf, ["back", "down_back", "down", "down_forward", "forward"]) or _match_sequence(buf, ["back", "down", "forward"])
		"360":  # 全方向1周
			return _check_360(buf)
		"QCFx2":  # 236236: QCF2回
			return _check_double_qcf(buf)
		"360x2":  # 720: 2回転
			return _check_720(buf)
	
	return false

func _match_sequence(buf: Array, seq: Array) -> bool:
	if buf.size() < seq.size():
		return false
	
	# バッファの後ろからシーケンスを探す
	var buf_idx = buf.size() - 1
	var seq_idx = seq.size() - 1
	var tolerance = 3  # 多少のギャップを許容
	
	while buf_idx >= 0 and seq_idx >= 0:
		if _dir_match(buf[buf_idx], seq[seq_idx]):
			seq_idx -= 1
			if seq_idx >= 0:
				buf_idx -= 1  # 次の一致を探す
		else:
			buf_idx -= 1
	
	return seq_idx < 0  # 全要素一致

func _dir_match(a: String, b: String) -> bool:
	# 方向名の一致判定（相対方向名で統一済み）
	if a == b: return true
	# 互換性: 絶対方向名が混入した場合のフォールバック
	if a == "forward": return b in ["right", "left"]
	if a == "back": return b in ["right", "left"]
	if a == "down_forward": return b in ["down_right", "down_left"]
	if a == "down_back": return b in ["down_left", "down_right"]
	if a == "up_forward": return b in ["up_right", "up_left"]
	if a == "up_back": return b in ["up_left", "up_right"]
	return false

func _check_360(buf: Array) -> bool:
	# 相対方向での全方向一周: forward, back, up, down をすべて含む
	var dirs = []
	for d in buf:
		if not d in dirs:
			dirs.append(d)
	var has_up = "up" in dirs or "up_forward" in dirs or "up_back" in dirs
	var has_down = "down" in dirs or "down_forward" in dirs or "down_back" in dirs
	var has_forward = "forward" in dirs or "up_forward" in dirs or "down_forward" in dirs
	var has_back = "back" in dirs or "up_back" in dirs or "down_back" in dirs
	return has_up and has_down and has_forward and has_back

func _check_double_qcf(buf: Array) -> bool:
	# 236236: QCFを2回
	var seq1 = ["down", "forward"]
	var seq2 = ["down", "forward"]
	return _match_two_sequences(buf, seq1, seq2)

func _check_720(buf: Array) -> bool:
	return _check_360(buf) and _check_360(buf)

func _match_two_sequences(buf: Array, seq1: Array, seq2: Array) -> bool:
	# バッファ内で2つのシーケンスを連続で検出
	var combined = seq1 + seq2
	return _match_sequence(buf, combined)

# ---- 攻撃実行 ----
func _try_normal_attack(button: String) -> void:
	if not _can_attack():
		return
	
	# チェーンコンボチェック
	if state in [State.ATTACK_LP, State.ATTACK_MP, State.ATTACK_HP, State.ATTACK_LK, State.ATTACK_MK, State.ATTACK_HK]:
		if not _can_chain_combo(button):
			return
	
	var attack_level = ""
	var attack_type = ""
	var attack_state = State.ATTACK_LP
	
	match button:
		"lp":
			attack_level = "light"
			attack_type = "punch"
			attack_state = State.ATTACK_LP
		"mp":
			attack_level = "medium"
			attack_type = "punch"
			attack_state = State.ATTACK_MP
		"hp":
			attack_level = "heavy"
			attack_type = "punch"
			attack_state = State.ATTACK_HP
		"lk":
			attack_level = "light"
			attack_type = "kick"
			attack_state = State.ATTACK_LK
		"mk":
			attack_level = "medium"
			attack_type = "kick"
			attack_state = State.ATTACK_MK
		"hk":
			attack_level = "heavy"
			attack_type = "kick"
			attack_state = State.ATTACK_HK
	
	var is_crouching = state == State.CROUCH
	var is_airborne = not is_grounded
	
	# 攻撃レベルを記録（チェーンコンボ用）
	current_attack_level = _get_attack_level(button)
	
	# 攻撃ステートに遷移
	change_state(attack_state)
	
	# キャンセルwindowをリセット（新規攻撃のアクティブ終了後に再設定）
	cancel_window_active = false
	
	# 攻撃データ作成
	var attack_data = _create_normal_attack(attack_level, attack_type, is_crouching, is_airborne)
	_execute_attack(button, attack_data)

func _create_normal_attack(level: String, type: String, crouching: bool, airborne: bool) -> Dictionary:
	var dmg_mult = 1.0
	var startup = 5
	var active = 4
	var recovery = 8
	
	match level:
		"light":
			dmg_mult = 0.4; startup = 4; active = 3; recovery = 6
		"medium":
			dmg_mult = 0.7; startup = 6; active = 4; recovery = 10
		"heavy":
			dmg_mult = 1.0; startup = 9; active = 5; recovery = 14
	
	var base_damage = 100.0 * (base_attack / 100.0)
	var damage = int(base_damage * dmg_mult)
	var hitstun = int(12 + dmg_mult * 8)
	var knockback = int(80 + dmg_mult * 60)
	
	var hitstun_type = "normal"
	if level == "heavy":
		hitstun_type = "knockdown"
	
	return {
		"damage": damage,
		"hitstun": hitstun,
		"knockback": knockback,
		"type": "normal",
		"level": level,
		"attack_type": type,
		"startup": startup,
		"active": active,
		"recovery": recovery,
		"crouching": crouching,
		"airborne": airborne,
		"hit_connect": false,
		"blockstun": int(hitstun * 0.6),
		"hitstun_type": hitstun_type
	}

func _can_attack() -> bool:
	match state:
		State.IDLE, State.WALK_FORWARD, State.WALK_BACKWARD, State.CROUCH:
			return true
		State.JUMP_UP, State.JUMP_FORWARD, State.JUMP_BACKWARD:
			return true
		State.ATTACK_LP, State.ATTACK_MP, State.ATTACK_HP, State.ATTACK_LK, State.ATTACK_MK, State.ATTACK_HK:
			return cancel_window_active
		State.HITSTUN_STAND, State.HITSTUN_CROUCH, State.HITSTUN_AIR:
			# 地上にいる相手へのエリアル追撃（自分が地上で相手が空中ヒットスタン時）
			return not is_grounded
	return false

func _get_attack_level(button: String) -> int:
	match button:
		"lp", "lk":
			return 0
		"mp", "mk":
			return 1
		"hp", "hk":
			return 2
	return -1

func _can_chain_combo(button: String) -> bool:
	if current_attack_level < 0:
		return true
	var new_level = _get_attack_level(button)
	if new_level > 2:
		return false
	# 同レベルチェーン（弱→弱）またはレベル昇格チェーン（弱→中→強）を許可
	if new_level >= current_attack_level:
		return true
	return false

func _get_combo_scaling() -> float:
	# コンボスケーリング（SF6風）:
	# 1-2ヒット目: 100%
	# 3ヒット目: 90%
	# 4ヒット目以降: 10%ずつ減衰, 最小10%
	if combo_count <= 2:
		return 1.0
	var scaling = 1.0 - (combo_count - 2) * 0.1
	return max(0.1, scaling)

# ---- フレーム管理ヘルパー ----
func _frames_to_sec(frames: int) -> float:
	return frames * (1.0 / 60.0)

func _sec_to_frames(sec: float) -> int:
	return int(sec * 60.0 + 0.5)

func _execute_attack(attack_name: String, data: Dictionary) -> void:
	var anim_name = attack_name
	
	# 空中判定
	if not is_grounded:
		anim_name = "air_" + anim_name
	
	# ステート変更
	state_locked = true
	current_attack = data
	
	# ヒットボックス有効化
	var startup_frames = data.get("startup", 5)
	var active_frames = data.get("active", 4)
	var recovery_frames = data.get("recovery", 8)
	
	# ノックバック方向補正
	if data.get("knockback", 0) > 0:
		data["knockback_dir"] = 1 if facing_right else -1
	
	state_timer = 0
	data["_elapsed"] = 0
	data["_startup"] = startup_frames
	data["_active"] = active_frames
	data["_recovery"] = recovery_frames
	data["_total"] = startup_frames + active_frames + recovery_frames
	
	# タイマーでヒットボックス管理
	_start_attack_timers(startup_frames, active_frames, recovery_frames)

func _start_attack_timers(startup: int, active: int, recovery: int) -> void:
	# フレームベースの攻撃管理
	current_attack["_startup"] = startup
	current_attack["_active"] = active
	current_attack["_recovery"] = recovery
	current_attack["_total"] = startup + active + recovery
	current_attack["_elapsed"] = 0  # 経過フレーム数
	# 秒数も設定（従来互換）
	state_timer = 0.0

func _execute_special(index: int) -> void:
	var specials = char_data.get("special_moves", [])
	if index < 0 or index >= specials.size():
		return
	
	var sp = specials[index]
	var damage = int(sp["damage"] * (base_attack / 100.0))
	var hitstun = sp.get("hitstun", 20)
	var knockback = sp.get("knockback", 100)
	
	var attack_data = {
		"damage": damage,
		"hitstun": hitstun,
		"knockback": knockback,
		"type": sp["type"],
		"level": "special",
		"attack_type": "special",
		"startup": 8,
		"active": 6,
		"recovery": 14,
		"meter_cost": sp.get("meter_cost", 0),
		"special_name": sp["name"],
		"hit_connect": false,
		"hitstun_type": sp.get("hitstun_type", "normal")
	}
	
	# ゲージ消費
	if attack_data.meter_cost > 0:
		if meter < attack_data.meter_cost * 100:
			return  # ゲージ不足
		meter -= attack_data.meter_cost * 100
		emit_signal("meter_changed", meter, max_meter)
	
	# キャンセル元の攻撃があれば、その攻撃の combo_count を引き継ぐ
	# 通常技→特殊技キャンセル
	if cancel_window_active:
		combo_timer = 0.5  # コンボタイマー維持
	
	change_state(State.SPECIAL_1)
	_execute_attack("special_" + str(index), attack_data)
	# 特殊技発動後はスーパーキャンセル可能（ヒット時）
	super_cancel_allowed = true

func _execute_super() -> void:
	var super_data = char_data.get("super_art", {})
	var required_meter = super_data.get("meter_cost", 3) * 100.0
	if meter < required_meter:
		return  # ゲージ不足
	
	# スーパーフラッシュ音+エフェクト
	SoundManager.play_se("super_flash")
	if battle_manager and battle_manager.effects_node:
		var super_color = Color(1, 1, 0.5)
		if char_data:
			var colors = char_data.get("colors", {})
			super_color = colors.get("accent", Color(1, 1, 0.5))
		battle_manager.effects_node.call("spawn_effect", 10, global_position, super_color, 1.5)
		battle_manager.effects_node.call("spawn_effect", 11, global_position, super_color, 1.2)
	
	var damage = int(super_data["damage"] * (base_attack / 100.0))
	
	var attack_data = {
		"damage": damage,
		"hitstun": 40,
		"knockback": 200,
		"type": super_data["type"],
		"level": "super",
		"attack_type": "super",
		"startup": 4,
		"active": 10,
		"recovery": 20,
		"meter_cost": 3,
		"super_name": super_data["name"],
		"hit_connect": false,
		"hitstun_type": "knockdown"
	}
	
	meter -= required_meter
	if meter < 0:
		meter = 0
	emit_signal("meter_changed", meter, max_meter)
	change_state(State.SUPER_ART)
	_execute_attack("super", attack_data)

# ---- 状態更新 ----
func _update_state(delta: float) -> void:
	match state:
		State.IDLE:
			velocity.x = 0
		
		State.WALK_FORWARD:
			var dir = 1 if facing_right else -1
			velocity.x = walk_speed * dir * (base_speed / 100.0)
		
		State.WALK_BACKWARD:
			var dir = -1 if facing_right else 1
			velocity.x = walk_speed * 0.7 * dir * (base_speed / 100.0)
		
		State.CROUCH:
			velocity.x = 0
		
		State.JUMP_UP:
			if state_timer < 0.05:
				velocity.y = jump_velocity
				velocity.x = 0
		
		State.JUMP_FORWARD:
			if state_timer < 0.05:
				velocity.y = jump_velocity
				velocity.x = walk_speed * 0.3 * (1 if facing_right else -1)
		
		State.JUMP_BACKWARD:
			if state_timer < 0.05:
				velocity.y = jump_velocity
				velocity.x = walk_speed * 0.2 * (-1 if facing_right else 1)
		
		State.BLOCK_STAND, State.BLOCK_CROUCH, State.BLOCK_AIR:
			velocity.x = 0
			if block_stun_timer <= 0:
				change_state(State.IDLE)
		
		State.HITSTUN_STAND, State.HITSTUN_CROUCH:
			velocity.x *= 0.85  # 慣性減衰
		
		State.HITSTUN_AIR:
			velocity.x *= 0.9
			velocity.y += juggle_gravity * delta
		
		State.KNOCKDOWN:
			if state_timer < 0.1:
				velocity.y = -200  # 跳ねる
			velocity.x *= 0.9
			if is_grounded and state_timer > 0.5:
				change_state(State.GETUP)
		
		State.GETUP:
			if state_timer > 0.3:
				change_state(State.IDLE)
		
		State.ATTACK_LP, State.ATTACK_MP, State.ATTACK_HP, State.ATTACK_LK, State.ATTACK_MK, State.ATTACK_HK:
			velocity.x = 0
			_handle_attack_state(delta)
		
		State.THROW:
			velocity.x = 0
			_handle_attack_state(delta)
		
		State.SPECIAL_1, State.SPECIAL_2, State.SPECIAL_3:
			_handle_special_state(delta)
		
		State.SUPER_ART:
			_handle_super_state(delta)
		
		State.DRIVE_IMPACT:
			if state_timer < 0.5:
				var dir = 1 if facing_right else -1
				velocity.x = 300 * dir  # 前進
			else:
				velocity.x = 0
			_handle_attack_state(delta)
		
		State.DRIVE_PARRY:
			velocity.x = 0
			# パーリー中はドライブゲージを消費
			if drive_parry_active:
				drive = max(0, drive - delta * 0.5)
				emit_signal("drive_changed", drive, max_drive)
				if drive <= 0:
					deactivate_drive_parry()
				elif not is_cpu:
					var prefix = "p1_" if player_index == 0 else "p2_"
					var mp_held = Input.is_action_pressed(prefix + "mp")
					var mk_held = Input.is_action_pressed(prefix + "mk")
					if not mp_held or not mk_held:
						deactivate_drive_parry()
			else:
				change_state(State.IDLE)
		
		State.DRIVE_RUSH:
			if state_timer < 0.15:
				var dir = 1 if facing_right else -1
				velocity.x = 500 * dir
			else:
				velocity.x = 0
				change_state(State.IDLE)

func _handle_attack_state(delta: float) -> void:
	# フレームカウンタ更新
	if current_attack.has("_elapsed"):
		current_attack["_elapsed"] = current_attack.get("_elapsed", 0) + 1
	
	var startup_f = current_attack.get("startup", 5)
	var active_f = current_attack.get("active", 4)
	var recovery_f = current_attack.get("recovery", 8)
	
	# フレームベース（優先）と秒数ベース（互換）の両方で評価
	var elapsed_frames = current_attack.get("_elapsed", _sec_to_frames(state_timer))
	
	var is_startup = elapsed_frames < startup_f
	var is_active = elapsed_frames >= startup_f and elapsed_frames < (startup_f + active_f)
	var is_recovery = elapsed_frames >= (startup_f + active_f) and elapsed_frames < (startup_f + active_f + recovery_f)
	var is_done = elapsed_frames >= (startup_f + active_f + recovery_f)
	
	var cancel_start = startup_f + active_f
	var cancel_end = cancel_start + int(recovery_f * 0.5)
	var super_end = startup_f + active_f + recovery_f
	
	# キャンセル可能window: アクティブ終了後〜リカバリ前半
	if elapsed_frames >= cancel_start and elapsed_frames < cancel_end:
		cancel_window_active = true
		super_cancel_allowed = true
	elif elapsed_frames >= cancel_end and elapsed_frames < super_end:
		cancel_window_active = false
		super_cancel_allowed = true  # リカバリ後半はスーパーキャンセルのみ
	else:
		cancel_window_active = false
		super_cancel_allowed = false
	
	# ヒットボックスON/OFF
	if is_active:
		hitbox.monitoring = true
		hitbox.monitorable = true
	else:
		hitbox.monitoring = false
		hitbox.monitorable = false
	
	# 硬直終了
	if is_done:
		state_locked = false
		cancel_window_active = false
		super_cancel_allowed = false
		current_attack_level = -1
		hit_connect_this_frame = false
		if is_grounded:
			change_state(State.IDLE)
		else:
			change_state(State.JUMP_UP)

func _handle_special_state(delta: float) -> void:
	# 特殊技のモーション制御
	var sp_index = state - State.SPECIAL_1
	var specials = char_data.get("special_moves", [])
	
	if sp_index < 0 or sp_index >= specials.size():
		change_state(State.IDLE)
		return
	
	var sp = specials[sp_index]
	
	# 飛び道具生成
	if sp["type"] == "projectile" and state_timer < 0.1:
		_spawn_projectile(sp)
	
	_handle_attack_state(delta)

func _handle_super_state(delta: float) -> void:
	if state_timer < 0.3:
		# 無敵時間
		invincible_timer = 0.3
	
	# スーパー演出
	if state_timer < 0.1:
		_spawn_super_effect()
	
	_handle_attack_state(delta)

func _spawn_projectile(sp_data: Dictionary) -> void:
	if not battle_manager:
		return
	var dir = 1 if facing_right else -1
	battle_manager.spawn_projectile(self, sp_data, dir)

func _spawn_super_effect() -> void:
	# スーパー発動エフェクト
	pass  # 後日実装

# ---- ヒット検出 ----
func _on_hurtbox_entered(area: Area2D) -> void:
	# 相手のヒットボックスが自分のハートボックスに当たった
	if not area.get_parent():
		return
	var attacker = area.get_parent()
	if attacker == self:
		return  # 自分自身の攻撃は無視
	if not attacker.has_method("get_current_attack"):
		return
	
	# 相手の現在の攻撃データを取得
	var attack_data = attacker.get_current_attack()
	if attack_data.empty():
		return
	if attack_data.get("hit_connect", false):
		return  # 既にヒット済み
	
	# ヒットを記録
	attack_data["hit_connect"] = true
	
	# ダメージ処理
	take_damage(attack_data, attacker)

func get_current_attack() -> Dictionary:
	return current_attack

# ---- ダメージ受付 ----
func take_damage(attack_data: Dictionary, attacker) -> void:
	if invincible_timer > 0:
		return
	
	# 攻撃者情報を保存（ガード方向判定などで使用）
	attack_data["_attacker"] = attacker
	
	# 防御判定 (ガード)
	if _check_block(attack_data):
		_block_attack(attack_data)
		return
	
	# アーマーチェック (ドライブインパクトなど)
	if armor_hits > 0:
		armor_hits -= 1
		if armor_hits <= 0:
			armor_timer = 0
		# アーマー時はヒットストップのみ
		SoundManager.play_se("drive_impact", 0.7)
		return
	
	# ドライブパーリーチェック
	if drive_parry_active:
		_perfect_parry(attack_data, attacker)
		return
	
	# ドライブブレイク: ドライブゲージが0で攻撃を受けるとブレイク
	if drive <= 0 and not drive_break_active:
		drive_break_active = true
		drive_break_timer = 4.0  # 4秒間ブレイク状態
		hit_stun_timer = max(hit_stun_timer, 30.0 / 60.0)  # 最低30Fのスタン
		SoundManager.play_se("drive_impact")
		if battle_manager and battle_manager.effects_node:
			battle_manager.effects_node.call("spawn_effect", 6, global_position, Color(1, 1, 1), 1.5)
		print("[DRIVE BREAK] Fighter ", player_index, " is in drive break!")
	
	# コンボカウント（スケーリング前に加算）
	combo_count += 1
	combo_timer = 0.3  # コンボタイマー短縮（よりシビアに）
	
	# ジャグル制限チェック（空中ヒットスタン中は juggle_count で制限）
	if state == State.HITSTUN_AIR and juggle_count >= max_juggle:
		# 空中追撃制限超過：ダメージ減少＋ノックバック減少
		juggle_gravity = 1500.0  # 急激に落下
	
	# ダメージスケーリング（コンボ補正）
	var raw_damage = attack_data.get("damage", 0)
	var def_mult = 100.0 / base_defense
	var scaling = _get_combo_scaling()
	var damage = int(raw_damage * def_mult * scaling)
	
	health -= damage
	if health < 0:
		health = 0
	
	emit_signal("health_changed", health, max_health)
	emit_signal("got_hit", attacker, damage)
	
	# 攻撃側に dealt_damage シグナルを送信（戦績統計用）
	if is_instance_valid(attacker):
		attacker.emit_signal("dealt_damage", self, damage, attack_data.get("name", ""))
	
	# ヒット音とエフェクト (攻撃レベルに応じて、ピッチバリエーション付き)
	var level = attack_data.get("level", "light")
	var attack_type = attack_data.get("type", "normal")
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var pitch_var = 0.9 + rng.randf() * 0.2  # 0.9〜1.1のランダムピッチ
	match level:
		"light":
			SoundManager.play_se("hit_light", 1.0, pitch_var)
			_spawn_hit_effect(0, attacker)
		"medium":
			SoundManager.play_se("hit_medium", 1.0, pitch_var)
			_spawn_hit_effect(1, attacker)
		"heavy":
			SoundManager.play_se("hit_heavy", 1.0, pitch_var)
			_spawn_hit_effect(2, attacker)
		"special":
			SoundManager.play_se("hit_special", 1.0, pitch_var * 0.95)
			_spawn_hit_effect(3, attacker)
		"super":
			SoundManager.play_se("hit_special", 1.2, 0.85)
			_spawn_hit_effect(4, attacker)
		_:
			SoundManager.play_se("hit_medium", 1.0, pitch_var)
			_spawn_hit_effect(1, attacker)
	
	# ヒットストップ（両者をNフレーム停止）
	var hitstop_frames = 6  # デフォルト弱
	match level:
		"light":   hitstop_frames = 6
		"medium":  hitstop_frames = 9
		"heavy":   hitstop_frames = 12
		"special": hitstop_frames = 14
		"super":   hitstop_frames = 22
	self.hitstop_timer = hitstop_frames
	if is_instance_valid(attacker):
		attacker.hitstop_timer = hitstop_frames
	
	# ヒットスタン
	var hitstun = attack_data.get("hitstun", 15)
	hit_stun_timer = hitstun * (1.0/60.0)
	
	# ノックバック
	var kb = attack_data.get("knockback", 80)
	var kb_dir = attack_data.get("knockback_dir", 1)
	
	# 空中コンボ補正（ジャグル回数に応じてノックバック減少）
	if state in [State.HITSTUN_AIR, State.JUMP_UP, State.JUMP_FORWARD, State.JUMP_BACKWARD]:
		var juggle_scaling = max(0.5, 1.0 - juggle_count * 0.15)
		kb = int(kb * juggle_scaling)
	
	# ヒットスタンタイプ別処理
	var hitstun_type = attack_data.get("hitstun_type", "normal")
	match hitstun_type:
		"launch":
			velocity.x = kb * kb_dir * 0.5
			velocity.y = -400.0
			change_state(State.HITSTUN_AIR)
			# ジャグルカウント（空中にいる場合のみ）
			if not is_grounded or state == State.HITSTUN_AIR:
				juggle_count += 1
			juggle_gravity = 600.0 + juggle_count * 150.0  # 回数に応じて重力増加
		"knockdown":
			velocity.x = kb * kb_dir
			velocity.y = -kb * 0.5
			if is_grounded:
				change_state(State.KNOCKDOWN)
			else:
				change_state(State.HITSTUN_AIR)
				juggle_count += 1
		"wall_splat":
			velocity.x = kb * kb_dir * 1.5
			velocity.y = -100
			change_state(State.KNOCKDOWN)
		_:
			velocity.x = kb * kb_dir
			velocity.y = -kb * 0.3
			if not is_grounded:
				change_state(State.HITSTUN_AIR)
				juggle_count += 1
			elif state == State.CROUCH:
				change_state(State.HITSTUN_CROUCH)
			else:
				change_state(State.HITSTUN_STAND)
	
	# メーター獲得 (攻撃を受けると増加)
	meter = min(max_meter, meter + damage * 0.5)
	emit_signal("meter_changed", meter, max_meter)

func _check_block(attack_data: Dictionary) -> bool:
	var is_overhead = attack_data.get("overhead", false)
	var is_low = attack_data.get("low", false)
	
	# 立っている時のしゃがみガードでは中段は防げない
	if is_overhead and state == State.CROUCH:
		return false
	# 立ちガードでは下段は防げない
	if is_low and state in [State.IDLE, State.WALK_FORWARD, State.WALK_BACKWARD]:
		return false
	
	# --- めくり対応: 攻撃側の位置からガード方向を決定 ---
	# 攻撃者が自分の左側にいれば「右」がガード方向
	# 攻撃者が自分の右側にいれば「左」がガード方向
	var attacker = attack_data.get("_attacker", null)
	var block_dir_needed = facing_right  # default: facing_rightなら左ガード
	
	if attacker and is_instance_valid(attacker):
		# 攻撃者が自分の左側にいる → 右方向に後退してガード
		# 攻撃者が自分の右側にいる → 左方向に後退してガード
		block_dir_needed = attacker.global_position.x > global_position.x
		# block_dir_needed = true → 攻撃者は右側 → 左入力でガード
		# block_dir_needed = false → 攻撃者は左側 → 右入力でガード
	
	# ガード方向判定
	var prefix = "p1_" if player_index == 0 else "p2_"
	
	if not is_cpu:
		if Input.is_action_pressed(prefix + "left") or Input.is_action_pressed(prefix + "right"):
			var held_dir = 0
			if Input.is_action_pressed(prefix + "left"): held_dir -= 1
			if Input.is_action_pressed(prefix + "right"): held_dir += 1
			# 攻撃者の位置から見て後ろ方向に入力があればガード
			var guard_back = (held_dir < 0 and block_dir_needed) or (held_dir > 0 and not block_dir_needed)
			if guard_back:
				if Input.is_action_pressed(prefix + "down"):
					return true  # しゃがみガード
				return true  # 立ちガード
	
	return false

func _block_attack(attack_data: Dictionary) -> void:
	var raw_damage = attack_data.get("damage", 0)
	var chip_damage = int(raw_damage * 0.05)  # 5%のチップダメージ
	
	# ガード音 + エフェクト
	SoundManager.play_se("block")
	if battle_manager and battle_manager.effects_node:
		battle_manager.effects_node.call("spawn_effect", 5, global_position, Color(0.5, 0.8, 1.0), 0.8)
	
	health -= chip_damage
	if health < 0:
		health = 0
	
	emit_signal("health_changed", health, max_health)
	
	# ガード時ヒットストップ（被弾時より短め）
	var blockstop_frames = 4
	match attack_data.get("level", "light"):
		"light":   blockstop_frames = 4
		"medium":  blockstop_frames = 6
		"heavy":   blockstop_frames = 9
		"special": blockstop_frames = 10
		"super":   blockstop_frames = 14
	self.hitstop_timer = blockstop_frames
	var attacker = attack_data.get("_attacker")
	if is_instance_valid(attacker):
		attacker.hitstop_timer = blockstop_frames
	
	# ガード硬直
	block_stun_timer = attack_data.get("blockstun", 10) * (1.0/60.0)
	
	# ノックバック (ガード時は半分)
	var kb = attack_data.get("knockback", 80) * 0.5
	var kb_dir = -1 if facing_right else 1  # 後ろに
	velocity.x = kb * kb_dir
	
	# ガード状態へ
	if state == State.CROUCH or state == State.CROUCH_WALK:
		change_state(State.BLOCK_CROUCH)
	else:
		change_state(State.BLOCK_STAND)
	
	# メーター増加
	meter = min(max_meter, meter + chip_damage * 0.5)
	emit_signal("meter_changed", meter, max_meter)

# ---- エフェクト生成ヘルパー ----
func _spawn_hit_effect(effect_type: int, attacker) -> void:
	if battle_manager and battle_manager.effects_node:
		var color = Color(1, 1, 1)
		if attacker and attacker.char_data:
			var colors = attacker.char_data.get("colors", {})
			color = colors.get("accent", Color(1, 1, 1))
		var hit_pos = global_position
		battle_manager.effects_node.call("spawn_effect", effect_type, hit_pos, color, 1.0)
		print("[FX] Spawned effect type=", effect_type, " at ", hit_pos)

func _perfect_parry(attack_data: Dictionary, attacker) -> void:
	# パーフェクトパーリー: 相手に大きな隙
	drive -= 0.5
	emit_signal("drive_changed", drive, max_drive)
	
	# パーリー成功で反撃チャンス
	state_locked = false
	change_state(State.IDLE)
	
	# 相手の隙を増やす
	attacker.hit_stun_timer = 20 * (1.0/60.0)

# ---- 状態遷移 ----
func change_state(new_state: int) -> void:
	if new_state == state:
		return
	
	# キャンセルwindowリセット
	cancel_window_active = false
	super_cancel_allowed = false
	if not (new_state in [State.ATTACK_LP, State.ATTACK_MP, State.ATTACK_HP, State.ATTACK_LK, State.ATTACK_MK, State.ATTACK_HK]):
		current_attack_level = -1
	
	prev_state = state
	state = new_state
	state_timer = 0
	
	# 状態別初期化
	match new_state:
		State.IDLE:
			velocity.x = 0
			state_locked = false
			hitbox.monitoring = false
			hitbox.monitorable = false
		State.KNOCKDOWN:
			velocity.y = -300
			hitbox.monitoring = false
		State.GETUP:
			invincible_timer = 0.15
		State.JUMP_UP, State.JUMP_FORWARD, State.JUMP_BACKWARD:
			SoundManager.play_se("jump")
	
	emit_signal("state_changed", state)

# ---- 向き制御 ----
func _facing_check(move_dir: float) -> void:
	if move_dir > 0:
		facing_right = true
	elif move_dir < 0:
		facing_right = false

func face_opponent(opponent_pos: Vector2) -> void:
	facing_right = opponent_pos.x > global_position.x

# ---- 方向変換 ----
func _dir_to_name(dir: Vector2) -> String:
	if dir == Vector2.ZERO:
		return "neutral"
	
	# 常に相対方向名（forward/back）で出力する
	# P1/P2どちらでも同じ入力で同じ必殺技が出る
	var is_facing = facing_right
	
	var name_parts = []
	if dir.y < 0: name_parts.append("up")
	if dir.y > 0: name_parts.append("down")
	
	# 相対方向: 前方＝forward、後方＝back
	if dir.x > 0:
		name_parts.append("forward" if is_facing else "back")
	elif dir.x < 0:
		name_parts.append("back" if is_facing else "forward")
	
	return PoolStringArray(name_parts).join("_")

# ---- ビジュアル更新 ----
func _update_visual(delta: float) -> void:
	if not visual_node:
		return
	
	if visual_node.has_method("update_visual"):
		visual_node.update_visual(self, delta)

# ---- ドライブシステム ----
func activate_drive_impact() -> void:
	if drive < 2.0:
		return
	if not (state in [State.IDLE, State.WALK_FORWARD, State.WALK_BACKWARD]):
		return
	
	SoundManager.play_se("drive_impact")
	if battle_manager and battle_manager.effects_node:
		battle_manager.effects_node.call("spawn_effect", 6, global_position, Color(1.0, 0.2, 0.1), 1.2)
	drive -= 2.0
	emit_signal("drive_changed", drive, max_drive)
	
	armor_hits = 2
	armor_timer = 0.5
	
	# 閃光演出（SF6のDI閃光）
	if battle_manager and battle_manager.effects_node:
		battle_manager.effects_node.call("spawn_effect", 10, global_position, Color(1.0, 0.2, 0.1), 1.5)
	
	var attack_data = {
		"damage": 200,
		"hitstun": 30,
		"knockback": 200,
		"type": "drive_impact",
		"level": "heavy",
		"startup": 22,  # 22Fに増加（見てから反応可能に）
		"active": 6,
		"recovery": 18,
		"overhead": false,
		"wall_splat": true
	}
	
	change_state(State.DRIVE_IMPACT)
	_execute_attack("drive_impact", attack_data)

func activate_drive_rush() -> void:
	var cost = 2.0
	# キャンセルDR（通常技キャンセル）は1ゲージ
	if cancel_window_active:
		cost = 1.0
	if drive < cost:
		return
	if not (state in [State.IDLE, State.WALK_FORWARD, State.WALK_BACKWARD]) and not cancel_window_active:
		return
	
	SoundManager.play_se("drive_rush")
	if battle_manager and battle_manager.effects_node:
		var dir_vec = Vector2(1 if facing_right else -1, 0)
		battle_manager.effects_node.call("spawn_effect", 8, global_position, Color(0.3, 0.7, 1.0), 1.0, {"direction": dir_vec})
	drive -= cost
	emit_signal("drive_changed", drive, max_drive)
	change_state(State.DRIVE_RUSH)
	state_timer = 0
	var dir = 1 if facing_right else -1
	velocity.x = 500 * dir

func activate_drive_parry() -> void:
	if drive < 0.5:
		return
	if not (state in [State.IDLE, State.WALK_FORWARD, State.WALK_BACKWARD]):
		return
	
	SoundManager.play_se("drive_parry")
	if battle_manager and battle_manager.effects_node:
		battle_manager.effects_node.call("spawn_effect", 7, global_position, Color(0.2, 0.5, 1.0), 1.0)
	drive_parry_active = true
	state_locked = true
	change_state(State.DRIVE_PARRY)
	state_timer = 0
	velocity.x = 0

func deactivate_drive_parry() -> void:
	drive_parry_active = false
	state_locked = false
	if state == State.DRIVE_PARRY:
		change_state(State.IDLE)

func activate_drive_reversal() -> void:
	if drive < 3.0:
		return
	if hit_stun_timer <= 0 and block_stun_timer <= 0:
		return
	
	drive -= 3.0
	emit_signal("drive_changed", drive, max_drive)
	
	if battle_manager and battle_manager.effects_node:
		battle_manager.effects_node.call("spawn_effect", 9, global_position, Color(1.0, 0.8, 0.1), 1.0)
	
	invincible_timer = 0.2
	
	var attack_data = {
		"damage": 150,
		"hitstun": 25,
		"knockback": 150,
		"type": "drive_reversal",
		"level": "medium",
		"startup": 13,  # 13Fに増加（被ガード時の確定反撃を抑制）
		"active": 4,
		"recovery": 16
	}
	
	hit_stun_timer = 0
	block_stun_timer = 0
	_execute_attack("drive_reversal", attack_data)
	change_state(State.DRIVE_REVERSAL)

# ---- リセット ----
func reset_round() -> void:
	health = max_health
	meter = 0
	drive = max_drive
	stun = 0
	combo_count = 0
	juggle_count = 0
	juggle_gravity = 800.0
	combo_timer = 0.0
	cancel_window_active = false
	super_cancel_allowed = false
	current_attack_level = -1
	hit_stun_timer = 0
	hitstop_timer = 0
	block_stun_timer = 0
	invincible_timer = 0
	state_locked = false
	drive_break_active = false
	drive_break_timer = 0.0
	velocity = Vector2.ZERO
	is_grounded = true
	drive_parry_active = false
	
	emit_signal("health_changed", health, max_health)
	emit_signal("meter_changed", meter, max_meter)
	emit_signal("drive_changed", drive, max_drive)
	
	change_state(State.IDLE)

# ---- CPU向け公開メソッド ----
func cpu_execute_special(index: int) -> void:
	_execute_special(index)

func cpu_execute_super() -> void:
	_execute_super()

func set_fighter_position(pos: Vector2, facing: bool) -> void:
	global_position = pos
	facing_right = facing

# ---- ユーティリティ ----
func is_opponent_facing() -> bool:
	if not battle_manager:
		return true
	var opp = battle_manager.get_opponent(self)
	if not opp:
		return true
	return opp.facing_right

func get_opponent() -> Node:
	if battle_manager:
		return battle_manager.get_opponent(self)
	return null

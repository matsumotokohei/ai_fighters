extends Node
# ============================================================
# CPUController.gd — CPU対戦AI
# ファイターの状態に応じた行動決定
# ============================================================

enum AIState { NEUTRAL, APPROACH, ATTACK, RETREAT, DEFEND, SPECIAL }

var fighter = null
var opponent = null
var difficulty: int = 1  # 0=Easy, 1=Normal, 2=Hard, 3=Expert

# AI内部状態
var ai_state: int = AIState.NEUTRAL
var action_timer: float = 0.0
var decision_timer: float = 0.0
var attack_cooldown: float = 0.0
var current_input_dir: Vector2 = Vector2.ZERO
var current_buttons: Array = []

# コンボ管理
var combo_chain: Array = []       # 実行予定のコンボチェーン
var combo_step: int = 0
var combo_timer: float = 0.0
var was_attacking: bool = false
var opponent_hit_last_frame: bool = false

# 方向転換制限（瞬時振り向き防止）
var turn_cooldown: float = 0.0
var last_facing: bool = true

# フレームトラップ認識（ガード後の遅らせ行動）
var frame_trap_awareness: float = 0.0  # 0.0=常に即反応, 1.0=必ず遅らせる

# ---- 新規: 追跡用変数 ----
# 対空追跡
var opponent_jump_dir: int = 0       # 相手のジャンプ方向 (-1=back, 0=up, 1=forward)
var opponent_jump_timer: float = 0.0 # 相手がジャンプしてからの経過時間
var opponent_was_airborne: bool = false

# 空振り/確反追跡
var opponent_attack_whiffed: bool = false  # 相手が攻撃を空振りした
var opponent_attack_end_timer: float = 0.0 # 相手の攻撃終了後経過時間
var opponent_was_attacking: bool = false
var opponent_was_in_recovery: bool = false

# コンボヒット確認用
var last_combo_count: int = 0
var hit_confirmed: bool = false
var hit_confirm_timer: float = 0.0

# 起き上がり管理
enum WakeUpOption { NORMAL, DELAY, BACK_ROLL, REVERSAL_SPECIAL, REVERSAL_SUPER, BLOCK }
var wakeup_choice: int = WakeUpOption.NORMAL
var wakeup_decision_made: bool = false

# フレームトラップ: 相手のガード連続数
var opponent_block_count: int = 0
var block_string_timer: float = 0.0

# コーナー認識
var in_corner: bool = false
var opponent_in_corner: bool = false

# コンボルート選択
enum ComboRoute { LIGHT_CONFIRM, MEDIUM_CONFIRM, HEAVY_PUNISH, DRIVE_RUSH_COMBO }

# 難易度によるパラメーター
var reaction_time: float = 0.15   # 反応時間 (秒)
var decision_interval: float = 0.3  # 思考間隔
var combo_chance: float = 0.3     # コンボに行く確率
var block_chance: float = 0.6     # ガード確率
var special_chance: float = 0.2   # 必殺技を使う確率
var anti_air_chance: float = 0.3  # 対空確率
var punish_chance: float = 0.4    # 確反取得確率

# ---- 新規: 拡張難易度パラメータ ----
var wakeup_reversal_chance: float = 0.1   # 起き上がりリバーサル率
var wakeup_backdash_chance: float = 0.1   # 起き上がりバックダッシュ率
var frame_trap_chance: float = 0.2        # フレームトラップ実行率
var crossup_chance: float = 0.15          # クロスアップ飛び込み率
var corner_escape_chance: float = 0.3     # コーナー脱出率
var drive_rush_combo_chance: float = 0.2  # ドライブラッシュコンボ率
var punish_max_chance: float = 0.5        # 最大 punish 選択率
var anti_air_precise_chance: float = 0.3  # 精密対空（空中の相手に最適な技）率

func _ready() -> void:
	set_physics_process(true)
	_update_difficulty_params()

func _update_difficulty_params() -> void:
	match difficulty:
		0:  # Easy
			reaction_time = 0.4
			decision_interval = 0.8
			combo_chance = 0.1
			block_chance = 0.3
			special_chance = 0.1
			anti_air_chance = 0.1
			punish_chance = 0.05
			frame_trap_awareness = 0.0
			wakeup_reversal_chance = 0.02
			wakeup_backdash_chance = 0.05
			frame_trap_chance = 0.05
			crossup_chance = 0.05
			corner_escape_chance = 0.1
			drive_rush_combo_chance = 0.0
			punish_max_chance = 0.1
			anti_air_precise_chance = 0.1
		1:  # Normal
			reaction_time = 0.2
			decision_interval = 0.5
			combo_chance = 0.25
			block_chance = 0.55
			special_chance = 0.2
			anti_air_chance = 0.3
			punish_chance = 0.2
			frame_trap_awareness = 0.3
			wakeup_reversal_chance = 0.08
			wakeup_backdash_chance = 0.12
			frame_trap_chance = 0.12
			crossup_chance = 0.1
			corner_escape_chance = 0.25
			drive_rush_combo_chance = 0.05
			punish_max_chance = 0.25
			anti_air_precise_chance = 0.25
		2:  # Hard
			reaction_time = 0.1
			decision_interval = 0.25
			combo_chance = 0.4
			block_chance = 0.75
			special_chance = 0.35
			anti_air_chance = 0.5
			punish_chance = 0.4
			frame_trap_awareness = 0.5
			wakeup_reversal_chance = 0.18
			wakeup_backdash_chance = 0.2
			frame_trap_chance = 0.25
			crossup_chance = 0.18
			corner_escape_chance = 0.4
			drive_rush_combo_chance = 0.12
			punish_max_chance = 0.45
			anti_air_precise_chance = 0.5
		3:  # Expert
			reaction_time = 0.05
			decision_interval = 0.1
			combo_chance = 0.6
			block_chance = 0.9
			special_chance = 0.5
			anti_air_chance = 0.7
			punish_chance = 0.6
			frame_trap_awareness = 0.7
			wakeup_reversal_chance = 0.35
			wakeup_backdash_chance = 0.3
			frame_trap_chance = 0.4
			crossup_chance = 0.3
			corner_escape_chance = 0.6
			drive_rush_combo_chance = 0.25
			punish_max_chance = 0.7
			anti_air_precise_chance = 0.75

func _physics_process(delta: float) -> void:
	if not fighter or not opponent:
		return
	if not fighter.is_inside_tree():
		return
	if fighter.health <= 0:
		current_input_dir = Vector2.ZERO
		current_buttons = []
		return
	
	# 方向転換制限（瞬時に振り向かない）
	turn_cooldown -= delta
	if fighter.facing_right != last_facing:
		if turn_cooldown > 0:
			# 強制的に向きを戻す
			fighter.facing_right = last_facing
		else:
			last_facing = fighter.facing_right
	
	# コンボ追跡
	_combo_tracking(delta)
	
	# ---- 新規: 対戦追跡 ----
	_track_opponent_state(delta)
	
	# タイマー更新
	decision_timer -= delta
	attack_cooldown -= delta
	action_timer -= delta
	combo_timer -= delta
	opponent_attack_end_timer -= delta
	
	# 空振り検出タイマー
	if opponent_attack_end_timer <= 0:
		opponent_attack_whiffed = false
	
	# コンボ実行中
	if combo_chain.size() > 0 and combo_step < combo_chain.size():
		_execute_combo(delta)
		return
	
	# 定期的に意思決定
	if decision_timer <= 0:
		decision_timer = decision_interval + randf() * 0.1
		_make_decision()
	
	# 行動実行
	_execute_decision(delta)

# ---- 新規: 対戦追跡（対空・空振り・ヒット確認・コーナー） ----
func _track_opponent_state(delta: float) -> void:
	if not fighter or not opponent:
		return
	
	# ---- 相手のジャンプ方向を追跡 ----
	var opp_was_airborne = opponent_was_airborne
	opponent_was_airborne = opponent.state in [opponent.State.JUMP_UP, opponent.State.JUMP_FORWARD, opponent.State.JUMP_BACKWARD]
	
	if opponent_was_airborne and not opp_was_airborne:
		# ジャンプ開始を検出 → 方向を記録
		opponent_jump_timer = 0.0
		if opponent.state == opponent.State.JUMP_FORWARD:
			opponent_jump_dir = 1   # 前ジャンプ
		elif opponent.state == opponent.State.JUMP_BACKWARD:
			opponent_jump_dir = -1  # 後ろジャンプ
		else:
			opponent_jump_dir = 0   # 垂直ジャンプ
	elif opponent_was_airborne:
		opponent_jump_timer += delta
	elif not opponent_was_airborne:
		opponent_jump_dir = 0
		opponent_jump_timer = 0.0
	
	# ---- 相手の攻撃空振り検出 ----
	var opp_attacking = opponent.state in [opponent.State.ATTACK_LP, opponent.State.ATTACK_MP, opponent.State.ATTACK_HP,
		opponent.State.ATTACK_LK, opponent.State.ATTACK_MK, opponent.State.ATTACK_HK,
		opponent.State.SPECIAL_1, opponent.State.SPECIAL_2, opponent.State.SPECIAL_3]
	
	# 攻撃が終わった瞬間を検出
	if opp_was_attacking and not opp_attacking:
		# 攻撃が終了 → この攻撃が空振りかどうか
		# hit_connect_this_frame が立っていなかったら空振り
		if not opponent.hit_connect_this_frame:
			opponent_attack_whiffed = true
			opponent_attack_end_timer = 1.0  # 1秒間記憶
	opp_was_attacking = opp_attacking
	
	# ---- ヒット確認（自ヒット→コンボ継続） ----
	if fighter.combo_count > last_combo_count:
		hit_confirmed = true
		hit_confirm_timer = 0.3  # 0.3秒間はヒット確認状態
	elif hit_confirm_timer > 0:
		hit_confirm_timer -= delta
		if hit_confirm_timer <= 0:
			hit_confirmed = false
	if fighter.combo_count == 0:
		hit_confirmed = false
	last_combo_count = fighter.combo_count
	
	# ---- 相手のガード連続検出（フレームトラップ用） ----
	if opponent.state in [opponent.State.BLOCK_STAND, opponent.State.BLOCK_CROUCH, opponent.State.BLOCK_AIR]:
		if block_string_timer > 0:
			opponent_block_count += 1
		else:
			opponent_block_count = 0
		block_string_timer = 0.5
	else:
		block_string_timer -= delta
		if block_string_timer <= 0:
			opponent_block_count = 0
	
	# ---- コーナー検出 ----
	if fighter.battle_manager:
		var stage_width = fighter.battle_manager.stage_width if "stage_width" in fighter.battle_manager else 800
		var half = stage_width * 0.5
		var fighter_x = fighter.global_position.x
		var opp_x = opponent.global_position.x
		# 画面端から150px以内を「コーナー」とする
		in_corner = abs(fighter_x) > half - 150
		opponent_in_corner = abs(opp_x) > half - 150


func _combo_tracking(delta: float) -> void:
	if not fighter or not opponent:
		return
	# 相手がヒットスタン中かチェック（コンボ継続条件）
	var opp_in_hitstun = opponent.state in [opponent.State.HITSTUN_STAND, opponent.State.HITSTUN_CROUCH, opponent.State.HITSTUN_AIR, opponent.State.KNOCKDOWN]
	var fighter_attacking = fighter.state in [fighter.State.ATTACK_LP, fighter.State.ATTACK_MP, fighter.State.ATTACK_HP, fighter.State.ATTACK_LK, fighter.State.ATTACK_MK, fighter.State.ATTACK_HK, fighter.State.SPECIAL_1, fighter.State.SPECIAL_2, fighter.State.SPECIAL_3, fighter.State.SUPER_ART, fighter.State.DRIVE_IMPACT]
	
	# 攻撃がヒットした瞬間を検出
	var hit_this_frame = fighter.combo_count > 0 and not was_attacking
	was_attacking = fighter_attacking
	
	# コンボ開始条件: 攻撃がヒットし、相手がまだ硬直中
	if hit_this_frame and opp_in_hitstun:
		_plan_combo()
	
	# コンボタイムアウト
	if combo_timer <= 0:
		combo_chain = []
		combo_step = 0

func _plan_combo() -> void:
	# 状況に応じてコンボルートを選択
	if not fighter or not opponent:
		return
	var dist = abs(opponent.global_position.x - fighter.global_position.x)
	if dist < 80 and randf() < 0.4:
		_plan_combo_route(ComboRoute.LIGHT_CONFIRM)
	elif randf() < 0.5:
		_plan_combo_route(ComboRoute.MEDIUM_CONFIRM)
	else:
		_plan_combo_route(ComboRoute.HEAVY_PUNISH)

func _plan_combo_route(route: int) -> void:
	if not fighter or not opponent:
		return
	var combo_len = fighter.combo_count
	var max_combo = 2 + difficulty  # Easy=2, Normal=3, Hard=4, Expert=5
	
	combo_chain = []
	combo_step = 0
	
	match route:
		ComboRoute.LIGHT_CONFIRM:
			# ルート1: 小→小→小→特殊 (近距離クイック)
			if combo_len <= 1:
				combo_chain.append("lp")
			if combo_len <= 2:
				combo_chain.append("lk")
			if combo_len <= 3:
				combo_chain.append("mp")
			if combo_len <= 4 and _has_special() and randf() < special_chance:
				combo_chain.append("special")
				
		ComboRoute.MEDIUM_CONFIRM:
			# ルート2: 中→強→特殊 (中距離基本)
			if combo_len <= 1:
				combo_chain.append("mp")
			if combo_len <= 2:
				combo_chain.append("hp")
			if combo_len <= 3 and _has_special() and randf() < special_chance:
				combo_chain.append("special")
			if combo_len <= 4 and fighter.meter >= fighter.max_meter and randf() < 0.3 * (difficulty + 1) * 0.25:
				combo_chain.append("super")
				
		ComboRoute.HEAVY_PUNISH:
			# ルート3: 強→特殊→超 (確反/大チャンス)
			if combo_len <= 1:
				combo_chain.append("hp")
			if combo_len <= 2 and _has_special():
				combo_chain.append("special")
			if combo_len <= 3 and fighter.meter >= fighter.max_meter:
				combo_chain.append("super")
			elif combo_len <= 4 and _has_special():
				var specials = fighter.char_data.get("special_moves", [])
				if specials.size() > 1:
					var sp2 = specials[1].get("name", "")
					combo_chain.append("special2")
	
	combo_timer = 0.5  # 0.5秒以内に次の入力
	if Global.debug_mode:
		print("[CPU COMBO] Route=", route, " Planned: ", combo_chain)

func _execute_combo(delta: float) -> void:
	if combo_step >= combo_chain.size():
		combo_chain = []
		combo_step = 0
		return
	
	if not fighter or not opponent:
		return
	
	_facing_opponent()
	
	var action = combo_chain[combo_step]
	var opp_in_hitstun = opponent.state in [opponent.State.HITSTUN_STAND, opponent.State.HITSTUN_CROUCH, opponent.State.HITSTUN_AIR, opponent.State.KNOCKDOWN]
	
	if not opp_in_hitstun and fighter.combo_count > 0:
		# 相手がもう硬直していない→コンボ終了
		combo_chain = []
		combo_step = 0
		return
	
	match action:
		"lp":
			current_input_dir = Vector2.ZERO
			current_buttons = ["lp"]
		"mp":
			current_input_dir = Vector2.ZERO
			current_buttons = ["mp"]
		"hp":
			current_input_dir = Vector2.ZERO
			current_buttons = ["hp"]
		"lk":
			current_input_dir = Vector2.ZERO
			current_buttons = ["lk"]
		"mk":
			current_input_dir = Vector2.ZERO
			current_buttons = ["mk"]
		"hk":
			current_input_dir = Vector2.ZERO
			current_buttons = ["hk"]
		"special":
			if _has_special() and fighter.has_method("cpu_execute_special"):
				var specials = fighter.char_data.get("special_moves", [])
				if specials.size() > 0:
					var sp_idx = randi() % specials.size()
					fighter.cpu_execute_special(sp_idx)
					current_buttons = []
		"special2":
			if _has_special() and fighter.has_method("cpu_execute_special"):
				var specials = fighter.char_data.get("special_moves", [])
				if specials.size() > 1:
					fighter.cpu_execute_special(1)
					current_buttons = []
				elif specials.size() > 0:
					fighter.cpu_execute_special(0)
					current_buttons = []
		"super":
			if fighter.meter >= fighter.max_meter and fighter.has_method("cpu_execute_super"):
				fighter.cpu_execute_super()
				current_buttons = []
	
	combo_step += 1
	combo_timer = 0.3  # 次の入力までタイムアウト

func _make_decision() -> void:
	if not fighter or not opponent:
		return
	
	var dist = abs(opponent.global_position.x - fighter.global_position.x)
	var health_ratio = fighter.health / fighter.max_health
	var opp_health_ratio = opponent.health / opponent.max_health
	var fighter_state = fighter.state
	
	# 緊急回避 (被ヒット時)
	if fighter_state in [fighter.State.HITSTUN_STAND, fighter.State.HITSTUN_CROUCH, fighter.State.HITSTUN_AIR, fighter.State.BLOCK_STAND, fighter.State.BLOCK_CROUCH]:
		return  # 硬直中は何もしない
	
	# ノックダウン中
	if fighter_state == fighter.State.KNOCKDOWN:
		current_input_dir = Vector2.ZERO
		current_buttons = []
		return
	
	# 起き上がり
	if fighter_state == fighter.State.GETUP:
		_handle_wakeup()
		return
	
	# ---- 対空ルーチン（相手がジャンプ中）- 強化版 ----
	if opponent.state in [opponent.State.JUMP_UP, opponent.State.JUMP_FORWARD, opponent.State.JUMP_BACKWARD]:
		# 相手が飛び込もうとしている → 対空
		# 前ジャンプ or 垂直で距離が近い → 対空確定
		var jump_incoming = opponent_jump_dir >= 0 and dist < 250
		var crossup_attempt = opponent.state == opponent.State.JUMP_FORWARD and opponent.facing_right != fighter.facing_right
		if jump_incoming or crossup_attempt:
			if randf() < anti_air_chance:
				_do_anti_air()
				return
		# 後ろジャンプ（逃げ）→ 追いかける
		elif opponent_jump_dir < 0:
			# 追いかけは後続の距離判定に任せる
			pass
	
	# ---- 確反（相手が攻撃の空振り/回復中）- 強化版 ----
	var can_punish = _opponent_is_recovery() and dist < 250
	var opponent_whiffed = opponent_attack_whiffed and dist < 300
	if (can_punish or opponent_whiffed) and randf() < punish_chance:
		_do_punish()
		return
	
	# ---- フレームトラップ（相手がガード連続中）- 新規 ----
	if opponent_block_count >= 2 and dist < 150 and fighter.block_stun_timer <= 0:
		if randf() < frame_trap_chance:
			_do_frame_trap()
			return
	
	# ---- フレームトラップ認識（ガード後の遅らせ） ----
	if fighter.block_stun_timer > 0:
		# ガード中は次の行動を遅らせる
		if randf() < frame_trap_awareness:
			current_input_dir = Vector2.ZERO
			current_buttons = []
			return
	
	# ドライブゲージが少ない→ドライブパーリーをやめる
	if fighter.drive <= 0.5 and fighter.drive_parry_active:
		fighter.deactivate_drive_parry()
	
	# ---- 距離に応じた行動 ----
	if dist > 300:
		# 遠距離
		ai_state = AIState.APPROACH
		_handle_long_range()
		
	elif dist > 100:
		# 中距離
		ai_state = AIState.NEUTRAL
		_handle_mid_range()
		
	else:
		# 近距離
		ai_state = AIState.ATTACK
		_handle_close_range()
	
	# 防御判断 (攻撃を受ける可能性が高い場合)
	if _should_block():
		ai_state = AIState.DEFEND

func _handle_long_range() -> void:
	# 遠距離: 飛び道具か前進
	var r = randf()
	
	_facing_opponent()
	
	# 相手の飛び道具を回避
	if _opponent_projectile_coming():
		if randf() < 0.5:
			# ジャンプで回避
			current_input_dir = Vector2(0, -1)
			current_buttons = []
		else:
			# ガード
			var dir = -1 if fighter.facing_right else 1
			current_input_dir = Vector2(dir, 0)
			current_buttons = []
		return
	
	if _has_projectile() and r < 0.45:
		# 飛び道具を出す
		current_input_dir = Vector2.ZERO
		current_buttons = ["hp"]  # 特殊技用
	elif r < 0.70:
		# 前進
		current_input_dir = Vector2(1, 0) if fighter.facing_right else Vector2(-1, 0)
		current_buttons = []
	else:
		# 様子見
		current_input_dir = Vector2.ZERO
		current_buttons = []

func _opponent_projectile_coming() -> bool:
	if not is_instance_valid(opponent) or not is_instance_valid(fighter):
		return false
	if not fighter.battle_manager:
		return false
	# BattleManagerの飛びものリストをチェック
	var projs = fighter.battle_manager.projectiles
	for proj in projs:
		if not is_instance_valid(proj):
			continue
		if proj.owner_fighter == opponent:
			var dist = abs(proj.global_position.x - fighter.global_position.x)
			if dist < 200:
				return true
	return false

func _handle_mid_range() -> void:
	# 中距離: 牽制
	var r = randf()
	
	_facing_opponent()
	
	if r < 0.2:
		# 牽制パンチ
		current_input_dir = Vector2.ZERO
		current_buttons = ["mp"]
	elif r < 0.35:
		# 牽制キック
		current_input_dir = Vector2.ZERO
		current_buttons = ["mk"]
	elif r < 0.45:
		# ドライブインパクト
		if fighter.drive >= 2.0 and randf() < 0.15 * (difficulty + 1) * 0.25:
			fighter.activate_drive_impact()
			current_buttons = []
			return
		current_input_dir = Vector2.ZERO
		current_buttons = ["hk"]
	elif r < 0.50:
		# 飛び道具 (持っている場合)
		if _has_projectile() and randf() < 0.5:
			current_input_dir = Vector2.ZERO
			current_buttons = ["hp"]
		else:
			current_input_dir = Vector2.ZERO
			current_buttons = ["hk"]
	elif r < 0.70:
		# 前に出る
		current_input_dir = Vector2(1, 0) if fighter.facing_right else Vector2(-1, 0)
		current_buttons = []
	else:
		# 後退
		current_input_dir = Vector2(-1, 0) if fighter.facing_right else Vector2(1, 0)
		current_buttons = []

func _handle_close_range() -> void:
	# 近距離: 攻撃チャンス（強化版）
	var r = randf()
	
	_facing_opponent()
	
	# 近距離では基本停止して攻撃
	current_input_dir = Vector2.ZERO
	
	var dist = abs(opponent.global_position.x - fighter.global_position.x)
	
	# ---- コーナー圧力 ----
	if opponent_in_corner:
		# 相手が画面端 → より攻撃的に
		_corner_pressure()
		return
	
	# 相手が倒れている→起き攻め
	if opponent.state == opponent.State.KNOCKDOWN or opponent.state == opponent.State.GETUP:
		ai_state = AIState.ATTACK
		_handle_okizeme()
		return
	
	# 相手がヒットスタン中→コンボ継続チャンス
	var opp_in_hitstun = opponent.state in [opponent.State.HITSTUN_STAND, opponent.State.HITSTUN_CROUCH, opponent.State.HITSTUN_AIR]
	if opp_in_hitstun:
		if randf() < combo_chance and attack_cooldown <= 0:
			_plan_combo()
			return
		else:
			current_buttons = ["mp"]
			attack_cooldown = 0.15
			return
	
	# 相手がドライブブレイク中→大チャンス
	if opponent.drive_break_active:
		current_buttons = ["hp"]
		attack_cooldown = 0.1
		return
	
	if _opponent_is_attacking():
		# 相手が攻撃中→ガードか反撃
		if randf() < block_chance:
			ai_state = AIState.DEFEND
		else:
			# 割り込み
			if attack_cooldown <= 0:
				current_buttons = ["lp"]
				attack_cooldown = 0.3
			else:
				current_input_dir = Vector2.ZERO
				current_buttons = []
	else:
		# 自分の攻撃チャンス
		if attack_cooldown <= 0:
			# ---- ドライブラッシュからの接近（ゲージ余裕時） ----
			if fighter.drive >= 3.0 and dist > 80 and dist < 180 and randf() < drive_rush_combo_chance:
				fighter.activate_drive_rush()
				current_buttons = ["mp"]  # DRから中攻撃
				attack_cooldown = 0.2
				return
			
			# ---- スーパーアート (ゲージ最大時) ----
			if fighter.meter >= fighter.max_meter and randf() < 0.4 * (difficulty + 1) * 0.25:
				if fighter.has_method("cpu_execute_super"):
					fighter.cpu_execute_super()
					current_buttons = []
					attack_cooldown = 0.5
					return
			
			# ---- コンボ始動選択 ----
			if r < 0.12:
				current_buttons = ["lp"]  # 小足始動
			elif r < 0.24:
				current_buttons = ["lk"]  # 小K（下段始動）
			elif r < 0.38:
				current_buttons = ["mp"]  # 中P（主力）
			elif r < 0.48:
				current_buttons = ["hp"]  # 強P（リターン重視）
			elif r < 0.56:
				current_buttons = ["hk"]  # 強K（リーチ長）
			elif r < 0.63:
				# 必殺技 (直接実行)
				if _has_special() and randf() < special_chance:
					var specials = fighter.char_data.get("special_moves", [])
					if specials.size() > 0:
						var sp_idx = randi() % specials.size()
						if fighter.has_method("cpu_execute_special"):
							fighter.cpu_execute_special(sp_idx)
							current_buttons = []
							attack_cooldown = 0.4
							return
				current_buttons = ["mp"]
			elif r < 0.70:
				# 投げ（接近戦の要）
				current_buttons = ["lp", "lk"]
			elif r < 0.75:
				# ドライブインパクト
				if fighter.drive >= 2.0 and randf() < 0.2:
					fighter.activate_drive_impact()
					current_buttons = []
					return
				else:
					current_buttons = ["hp"]
			elif r < 0.85:
				# 屈み中K（下段牽制）
				current_input_dir = Vector2(0, 1)
				current_buttons = ["mk"]
			else:
				current_buttons = []
			attack_cooldown = 0.2
		else:
			current_buttons = []
			current_input_dir = Vector2.ZERO
	
	# ---- 飛び込み攻撃（強化版: クロスアップ対応） ----
	if r > 0.88 and is_instance_valid(opponent):
		if dist < 180:
			# クロスアップ飛び込み（難易度高で試行）
			if randf() < crossup_chance:
				# 相手の頭上を越える前ジャンプ
				var jump_dir = 1 if fighter.facing_right else -1
				current_input_dir = Vector2(jump_dir, -1)
				current_buttons = ["hk"]
			else:
				current_input_dir = Vector2(0, -1)  # 垂直ジャンプ
				current_buttons = ["hk"]

func _handle_okizeme() -> void:
	# 起き攻め: 相手の起き上がりにタイミングを合わせて攻撃
	if not opponent:
		return
	_facing_opponent()
	
	# 相手の起き上がりに重ねる
	var dist = abs(opponent.global_position.x - fighter.global_position.x)
	if dist > 80:
		# 距離を詰める
		var dir = 1 if fighter.facing_right else -1
		current_input_dir = Vector2(dir, 0)
		current_buttons = []
	elif opponent.state == opponent.State.GETUP:
		# 起き上がりに重ね: 中攻撃 or 投げ
		if randf() < 0.4:
			current_buttons = ["mp"]
		elif randf() < 0.6 and _has_special():
			# 起き上がりに必殺技
			var specials = fighter.char_data.get("special_moves", [])
			if specials.size() > 0 and fighter.has_method("cpu_execute_special"):
				var sp_idx = randi() % specials.size()
				fighter.cpu_execute_special(sp_idx)
				current_buttons = []
			else:
				current_buttons = ["hk"]
		else:
			current_buttons = ["hk"]
		attack_cooldown = 0.3
	else:
		# 倒れている間は間合いを詰める
		current_buttons = []
		var dir = 1 if fighter.facing_right else -1
		current_input_dir = Vector2(dir, 0)

# ---- 新規: 起き上がり選択肢 ----
func _handle_wakeup() -> void:
	if not fighter or not opponent:
		return
	
	current_input_dir = Vector2.ZERO
	current_buttons = []
	
	# 初回のみ起き上がり選択肢を決める
	if not wakeup_decision_made:
		wakeup_decision_made = true
		var r = randf()
		var reversa_chance = wakeup_reversal_chance
		var backdash_chance = wakeup_backdash_chance
		
		# 相手が近い → リバーサルを考える
		var dist = abs(opponent.global_position.x - fighter.global_position.x)
		var opponent_pressuring = dist < 120
		
		if opponent_pressuring:
			# 相手が攻めてきている → リバーサル or ガード
			if _has_special() and r < reversa_chance * 1.5:
				wakeup_choice = WakeUpOption.REVERSAL_SPECIAL
			elif fighter.meter >= fighter.max_meter and r < reversa_chance * 1.5 + 0.1:
				wakeup_choice = WakeUpOption.REVERSAL_SUPER
			elif r < reversa_chance * 1.5 + 0.1 + backdash_chance:
				wakeup_choice = WakeUpOption.BACK_ROLL
			else:
				wakeup_choice = WakeUpOption.BLOCK
		else:
			# 相手が遠い → 通常起き上がり
			wakeup_choice = WakeUpOption.NORMAL
	
	# 選択肢を実行
	match wakeup_choice:
		WakeUpOption.REVERSAL_SPECIAL:
			if _has_special() and fighter.has_method("cpu_execute_special"):
				var specials = fighter.char_data.get("special_moves", [])
				# 無敵技（DP）を優先
				var dp_idx = -1
				for i in range(specials.size()):
					var cmd = specials[i].get("command", "")
					if cmd in ["DP", "623"]:
						dp_idx = i
						break
				var sp_idx = dp_idx if dp_idx >= 0 else (randi() % specials.size())
				fighter.cpu_execute_special(sp_idx)
		
		WakeUpOption.REVERSAL_SUPER:
			if fighter.meter >= fighter.max_meter and fighter.has_method("cpu_execute_super"):
				fighter.cpu_execute_super()
		
		WakeUpOption.BACK_ROLL:
			# 後ろ入力（バックステップ）
			var dir = -1 if fighter.facing_right else 1
			current_input_dir = Vector2(dir, 0)
		
		WakeUpOption.BLOCK:
			# ガード方向入力
			var dir = -1 if fighter.facing_right else 1
			current_input_dir = Vector2(dir, 0)
		
		WakeUpOption.NORMAL, _:
			# 何もせず通常起き上がり
			pass


# ---- 新規: フレームトラップ ----
func _do_frame_trap() -> void:
	# 相手が何度かガードした後、隙間に攻撃を置く
	if not fighter or not opponent:
		return
	
	_facing_opponent()
	
	var dist = abs(opponent.global_position.x - fighter.global_position.x)
	
	if dist < 80:
		# 密着: 中→遅らせ強 or 投げ
		var r = randf()
		if r < 0.3:
			# 遅らせ中パンチ（フレームトラップ）
			current_input_dir = Vector2.ZERO
			current_buttons = ["mp"]
		elif r < 0.5:
			# 投げ（打撃を読んでガードしている相手に）
			current_buttons = ["lp", "lk"]
		elif r < 0.7:
			# 下段（しゃがみLK）
			current_input_dir = Vector2(0, 1)
			current_buttons = ["lk"]
		else:
			# 中段（ジャンプ攻撃 ish - 実際は立ちMKなど）
			current_input_dir = Vector2.ZERO
			current_buttons = ["mk"]
		attack_cooldown = 0.15
	elif dist < 150:
		# 中距離: 牽制→特殊技
		if _has_special() and randf() < 0.4:
			var specials = fighter.char_data.get("special_moves", [])
			if specials.size() > 0 and fighter.has_method("cpu_execute_special"):
				var sp_idx = randi() % specials.size()
				fighter.cpu_execute_special(sp_idx)
				current_buttons = []
				attack_cooldown = 0.3
				return
		current_input_dir = Vector2.ZERO
		current_buttons = ["mp"]
		attack_cooldown = 0.1
	else:
		# 遠距離: ドライブラッシュ接近 or 前進
		if fighter.drive >= 3.0 and randf() < drive_rush_combo_chance:
			fighter.activate_drive_rush()
			current_buttons = []
		else:
			var dir = 1 if fighter.facing_right else -1
			current_input_dir = Vector2(dir, 0)
			current_buttons = []


func _execute_decision(delta: float) -> void:
	match ai_state:
		AIState.DEFEND:
			_facing_opponent()
			# 後ろ入力 (ガード)
			var dir = -1 if fighter.facing_right else 1
			current_input_dir = Vector2(dir, 0)
			current_buttons = []
			
			# ドライブパーリー (中〜高難易度で使用)
			if fighter.drive >= 0.5 and randf() < 0.08 * (difficulty + 1):
				# パーリーは相手の攻撃が来そうな時に
				if _opponent_is_attacking() or randf() < 0.3:
					fighter.activate_drive_parry()
			
			# ドライブリバーサル (ガード中に切り返し)
			if fighter.drive >= 3.0 and fighter.block_stun_timer > 0.1 and randf() < 0.12 * (difficulty + 1):
				fighter.activate_drive_reversal()
			
			# まれにドライブラッシュで反撃
			if fighter.drive >= 3.0 and fighter.block_stun_timer <= 0 and randf() < 0.05 * difficulty:
				fighter.activate_drive_rush()
		
		AIState.APPROACH:
			# 相手に近づく
			_facing_opponent()
			var approach_dir = 1 if fighter.facing_right else -1
			current_input_dir = Vector2(approach_dir, 0)
		
		AIState.RETREAT:
			_facing_opponent()
			var retreat_dir = -1 if fighter.facing_right else 1
			current_input_dir = Vector2(retreat_dir, 0)
		
		AIState.NEUTRAL:
			# 微動
			if randf() < 0.5:
				current_input_dir = Vector2.ZERO
			else:
				_facing_opponent()
				var dir = 1 if randf() < 0.5 else -1
				current_input_dir = Vector2(dir, 0)
		
		AIState.SPECIAL:
			_facing_opponent()
			current_input_dir = _get_direction_to_opponent()
			current_buttons = ["hp"]

func _should_block() -> bool:
	if not fighter or not opponent:
		return false
	
	# 相手が攻撃中かチェック
	return _opponent_is_attacking() and randf() < block_chance

func _do_anti_air() -> void:
	# 対空: 状況に応じて最適な対空手段を選択
	_facing_opponent()
	
	if not opponent:
		return
	
	var dist = abs(opponent.global_position.x - fighter.global_position.x)
	var jump_is_forward = opponent_jump_dir >= 0
	var is_crossup = opponent.state == opponent.State.JUMP_FORWARD and opponent.facing_right != fighter.facing_right
	
	# ---- レベル1: DP/昇竜系対空（最優先: 無敵対空） ----
	if _has_special() and randf() < anti_air_precise_chance:
		var specials = fighter.char_data.get("special_moves", [])
		var dp_idx = -1
		var any_special_idx = -1
		for i in range(specials.size()):
			var sp = specials[i]
			var cmd = sp.get("command", "")
			if cmd in ["DP", "623"]:
				dp_idx = i
			if sp.get("type", "") != "projectile" and any_special_idx < 0:
				any_special_idx = i
		
		# DP持ちならDP対空
		if dp_idx >= 0 and fighter.has_method("cpu_execute_special"):
			if randf() < anti_air_precise_chance:
				fighter.cpu_execute_special(dp_idx)
				current_buttons = []
				attack_cooldown = 0.3
				return
		# DPなしでも近距離なら最初の非飛び道具特殊技
		elif any_special_idx >= 0 and dist < 120 and fighter.has_method("cpu_execute_special"):
			if randf() < anti_air_chance:
				fighter.cpu_execute_special(any_special_idx)
				current_buttons = []
				attack_cooldown = 0.3
				return
	
	# ---- レベル2: クロスカット対空（相手が裏回ろうとしている） ----
	if is_crossup and dist < 100:
		# 振り向き打撃 or 垂直ジャンプ回避
		current_input_dir = Vector2.ZERO
		current_buttons = ["hp"]
		attack_cooldown = 0.15
		return
	
	# ---- レベル3: 距離別通常技対空 ----
	if dist < 80:
		# 密着: 屈み強P（2HP）対空
		current_input_dir = Vector2(0, 1)  # 屈み入力
		current_buttons = ["hp"]
	elif dist < 180:
		# 中距離: 立ち強P or 強K
		current_input_dir = Vector2.ZERO
		if randf() < 0.5:
			current_buttons = ["hp"]
		else:
			current_buttons = ["hk"]
	else:
		# 遠距離ジャンプ: 後退またはジャンプ攻撃で迎撃
		if randf() < 0.4:
			# 後退
			var dir = -1 if fighter.facing_right else 1
			current_input_dir = Vector2(dir, 0)
			current_buttons = []
		else:
			# 前ジャンプ空対空
			current_input_dir = Vector2(0, -1)
			current_buttons = ["hk"]
	
	attack_cooldown = 0.2

func _opponent_is_recovery() -> bool:
	# 相手が攻撃の回復中か、空振り直後か → 反撃可能な状態を検出
	if not opponent:
		return false
	
	# ---- 方法A: 攻撃ステートかつ経過フレームから回復中判定 ----
	var recovery_states = [
		opponent.State.ATTACK_LP, opponent.State.ATTACK_MP, opponent.State.ATTACK_HP,
		opponent.State.ATTACK_LK, opponent.State.ATTACK_MK, opponent.State.ATTACK_HK,
		opponent.State.SPECIAL_1, opponent.State.SPECIAL_2, opponent.State.SPECIAL_3,
		opponent.State.DRIVE_IMPACT
	]
	if opponent.state in recovery_states:
		# state_frame（フレームカウンタ）を使って回復中を判定
		# 攻撃の"全体フレーム"目安:
		var total_frames = 20  # デフォルト
		match opponent.state:
			opponent.State.ATTACK_LP, opponent.State.ATTACK_LK:
				total_frames = 12
			opponent.State.ATTACK_MP, opponent.State.ATTACK_MK:
				total_frames = 18
			opponent.State.ATTACK_HP, opponent.State.ATTACK_HK:
				total_frames = 24
			opponent.State.SPECIAL_1, opponent.State.SPECIAL_2, opponent.State.SPECIAL_3:
				total_frames = 30
		
		# state_frame が total_frames の 60% を超えていれば回復中
		if opponent.state_frame > total_frames * 0.6:
			return true
	
	# ---- 方法B: 攻撃空振り直後 ----
	if opponent_attack_whiffed and opponent_attack_end_timer > 0:
		return true
	
	return false

func _do_punish() -> void:
	# 確反: 相手の隙の大きさ＋距離で最適な反撃を選択
	_facing_opponent()
	
	if not opponent:
		return
	
	var dist = abs(opponent.global_position.x - fighter.global_position.x)
	var has_meter = fighter.meter >= fighter.max_meter
	var has_drive = fighter.drive >= 2.0
	var recovery_big = opponent_attack_whiffed  # 空振りは大きな隙
	
	# ---- レベル1: スーパーアート確定反撃（最大ダメージ） ----
	if has_meter and dist < 180 and randf() < punish_max_chance:
		if fighter.has_method("cpu_execute_super"):
			fighter.cpu_execute_super()
			current_buttons = []
			attack_cooldown = 0.3
			return
	
	# ---- レベル2: ドライブインパクト確反 ----
	if has_drive and dist < 200 and randf() < punish_max_chance * 0.5:
		fighter.activate_drive_impact()
		current_buttons = []
		attack_cooldown = 0.2
		return
	
	# ---- レベル3: 距離別最大コンボ ----
	if dist < 80:
		_plan_combo_route(ComboRoute.HEAVY_PUNISH)
	elif dist < 180:
		_plan_combo_route(ComboRoute.MEDIUM_CONFIRM)
	else:
		_plan_combo_route(ComboRoute.LIGHT_CONFIRM)
	attack_cooldown = 0.1

func _opponent_is_attacking() -> bool:
	if not opponent:
		return false
	var atk_states = [
		opponent.State.ATTACK_LP, opponent.State.ATTACK_MP, opponent.State.ATTACK_HP,
		opponent.State.ATTACK_LK, opponent.State.ATTACK_MK, opponent.State.ATTACK_HK,
		opponent.State.SPECIAL_1, opponent.State.SPECIAL_2, opponent.State.SPECIAL_3,
		opponent.State.SUPER_ART, opponent.State.DRIVE_IMPACT
	]
	return opponent.state in atk_states

func _has_projectile() -> bool:
	if not fighter or not fighter.char_data:
		return false
	var specials = fighter.char_data.get("special_moves", [])
	for sp in specials:
		if sp["type"] == "projectile":
			return true
	return false

func _has_special() -> bool:
	if not fighter or not fighter.char_data:
		return false
	var specials = fighter.char_data.get("special_moves", [])
	return specials.size() > 0

func _facing_opponent() -> void:
	if not fighter or not opponent:
		return
	# 方向転換制限: 一定時間は向きを変えない
	if turn_cooldown > 0:
		return
	fighter.face_opponent(opponent.global_position)
	# 方向転換したらクールダウンを設定
	var facing_delay = 0.05 + reaction_time * 0.5
	turn_cooldown = facing_delay
	last_facing = fighter.facing_right

func _get_direction_to_opponent() -> Vector2:
	if not fighter or not opponent:
		return Vector2.ZERO
	var dir_x = 1 if opponent.global_position.x > fighter.global_position.x else -1
	return Vector2(dir_x, 0)

# ---- 外部から入力読み取り ----
func get_direction() -> Vector2:
	return current_input_dir

func get_buttons() -> Array:
	var btns = current_buttons.duplicate()
	current_buttons = []  # 1回だけ返す
	return btns

# ---- 設定 ----
func set_difficulty(diff: int) -> void:
	difficulty = diff
	_update_difficulty_params()

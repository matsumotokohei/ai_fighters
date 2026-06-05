extends Node2D
# ============================================================
# FighterVisual.gd — SF6ライクなキャラクター描画
# 有彩色ポリゴン＋表情＋コスチューム＋攻撃エフェクト
# ============================================================

# 棒人間のパーツ（全ポーズ関数で使用）
var head_pos: Vector2 = Vector2(0, -40)
var neck_pos: Vector2 = Vector2(0, -28)
var torso_top: Vector2 = Vector2(0, -28)
var torso_bottom: Vector2 = Vector2(0, 2)
var shoulder_l: Vector2 = Vector2(-7, -26)
var shoulder_r: Vector2 = Vector2(7, -26)
var elbow_l: Vector2 = Vector2(-12, -12)
var elbow_r: Vector2 = Vector2(12, -12)
var hand_l: Vector2 = Vector2(-14, 2)
var hand_r: Vector2 = Vector2(14, 2)
var hip_l: Vector2 = Vector2(-6, 2)
var hip_r: Vector2 = Vector2(6, 2)
var knee_l: Vector2 = Vector2(-8, 18)
var knee_r: Vector2 = Vector2(8, 18)
var foot_l: Vector2 = Vector2(-10, 36)
var foot_r: Vector2 = Vector2(10, 36)

# アニメーション補間用
var anim_timer: float = 0.0
var anim_frame: int = 0
var body_bob_offset: float = 0.0
var hit_flash_timer: float = 0.0
var hit_flash_intensity: float = 1.0

# 表情状態（フレーム毎に更新）
var _expression = {
	"eyebrow": "normal",
	"eye": "open",
	"mouth": "neutral",
}

func _ready() -> void:
	z_index = 10
	pass

func update_visual(fighter, delta: float) -> void:
	_update_animation(fighter, delta)
	update()  # _draw()呼び出し

func _update_animation(fighter, delta: float) -> void:
	anim_timer += delta
	
	# ヒットフラッシュ
	if hit_flash_timer > 0:
		hit_flash_timer -= delta
	
	# 体の揺れ
	match fighter.state:
		fighter.State.IDLE:
			body_bob_offset = sin(anim_timer * 2.0) * 1.0
		fighter.State.WALK_FORWARD, fighter.State.WALK_BACKWARD:
			body_bob_offset = sin(anim_timer * 8.0) * 2.0
		fighter.State.CROUCH:
			body_bob_offset = 0
		fighter.State.JUMP_UP, fighter.State.JUMP_FORWARD, fighter.State.JUMP_BACKWARD:
			body_bob_offset = -5.0
		fighter.State.HITSTUN_STAND, fighter.State.HITSTUN_CROUCH, fighter.State.HITSTUN_AIR:
			body_bob_offset = 0
			hit_flash_timer = 0.05
		fighter.State.KNOCKDOWN:
			hit_flash_timer = 0.1
		_:
			body_bob_offset = 0
	
	# 表情更新
	_update_expression(fighter)
	
	# 浮動小数点精度オーバーフロー防止
	if anim_timer > 1000.0:
		anim_timer = fmod(anim_timer, 1000.0)

func _draw() -> void:
	# デバッグ時のみ原点マーク表示
	if Global.debug_mode:
		draw_line(Vector2(-20, 0), Vector2(20, 0), Color(1, 0, 0, 0.5), 2)
		draw_line(Vector2(0, -20), Vector2(0, 20), Color(1, 0, 0, 0.5), 2)
		draw_circle(Vector2(0, 0), 5, Color(1, 0, 0, 0.3))
	
	if not get_parent() is KinematicBody2D:
		if Global.debug_mode:
			print("[FighterVisual] _draw() SKIP: parent is not KinematicBody2D")
		return
	var fighter = get_parent() as KinematicBody2D
	if not fighter.char_data or fighter.char_data.empty():
		if Global.debug_mode:
			print("[FighterVisual] _draw() SKIP: char_data empty")
		return
	
	var props = fighter.char_data.get("body_props", {})
	var colors = fighter.char_data.get("colors", {})
	var visuals = fighter.char_data.get("visuals", {})
	
	# プロポーション
	var head_size = props.get("head_size", 12)
	var torso_len = props.get("torso_len", 30)
	var arm_len = props.get("arm_len", 24)
	var leg_len = props.get("leg_len", 28)
	var thickness = props.get("thickness", 3)
	var shoulder_w = props.get("shoulder_width", 14)
	
	# ビジュアル設定
	var body_shape = visuals.get("body_shape", {})
	var build = body_shape.get("build", "athletic")
	var torso_shape = body_shape.get("torso_shape", "v")
	var shoulder_build = body_shape.get("shoulder_build", "broad")
	var waist_ratio = body_shape.get("waist_ratio", 0.65)
	var muscle_def = body_shape.get("muscle_definition", 0.0)
	
	# パレット（後方互換のためcolorsからフォールバック）
	var palette = visuals.get("palette", {})
	var primary = palette.get("primary", colors.get("body", Color(1, 1, 1)))
	var secondary = palette.get("secondary", colors.get("accent", Color(1, 1, 1)))
	var skin = palette.get("skin", colors.get("head", Color(1.0, 0.8, 0.6)))
	var hair = palette.get("hair", colors.get("hair", Color(0, 0, 0)))
	var dark = palette.get("dark", Color(0.5, 0.1, 0.05))
	var light = palette.get("light", Color(1, 0.6, 0.4))
	var outline = palette.get("outline", Color(0, 0, 0))
	var eye_color = palette.get("eye", Color(1, 1, 1))
	var pupil_color = palette.get("eye_pupil", Color(0, 0, 0))
	
	# ウエスト幅計算
	var waist_w = shoulder_w * waist_ratio
	
	# 向き
	var facing = fighter.facing_right
	
	# パーツ位置計算（状態に応じて）
	_calculate_pose(fighter, props)
	
	# Yオフセット（揺れ）
	var y_off = body_bob_offset
	var dir = 1 if facing else -1
	
	# ===== DRAWING ORDER (背面→前面) =====
	
	# 1. BACK ARM（左腕：背面）
	var shoulder_l_y = shoulder_l.y
	var elbow_l_y = elbow_l.y
	var hand_l_y = hand_l.y
	_draw_tapered_limb(
		Vector2(shoulder_l.x, shoulder_l_y + y_off),
		Vector2(elbow_l.x, elbow_l_y + y_off),
		thickness * 1.5, thickness * 1.0, skin, outline
	)
	_draw_tapered_limb(
		Vector2(elbow_l.x, elbow_l_y + y_off),
		Vector2(hand_l.x, hand_l_y + y_off),
		thickness * 1.0, thickness * 0.7, skin, outline
	)
	
	# 2. BACK LEG（左脚：背面）
	var hip_l_y = hip_l.y
	var knee_l_y = knee_l.y
	var foot_l_y = foot_l.y
	_draw_tapered_limb(
		Vector2(hip_l.x, hip_l_y + y_off),
		Vector2(knee_l.x, knee_l_y + y_off),
		thickness * 1.5, thickness * 1.3, primary, outline
	)
	_draw_tapered_limb(
		Vector2(knee_l.x, knee_l_y + y_off),
		Vector2(foot_l.x, foot_l_y + y_off),
		thickness * 1.3, thickness * 1.0, primary, outline
	)
	
	# 3. NECK
	var head_center = Vector2(head_pos.x, head_pos.y + y_off)
	_draw_neck(head_center, Vector2(torso_top.x, torso_top.y + y_off), head_size, skin, outline)
	
	# 4. TORSO BASE（肌色の素体）
	_draw_torso_polygon(
		Vector2(torso_top.x, torso_top.y + y_off),
		Vector2(torso_bottom.x, torso_bottom.y + y_off),
		shoulder_w, waist_w, 0, skin, outline, muscle_def
	)
	
	# 5. COSTUME（衣装）
	_draw_costume(fighter, props, palette, y_off)
	
	# 6. FRONT LEG（右脚：前面）
	var hip_r_y = hip_r.y
	var knee_r_y = knee_r.y
	var foot_r_y = foot_r.y
	_draw_tapered_limb(
		Vector2(hip_r.x, hip_r_y + y_off),
		Vector2(knee_r.x, knee_r_y + y_off),
		thickness * 1.5, thickness * 1.3, primary, outline
	)
	_draw_tapered_limb(
		Vector2(knee_r.x, knee_r_y + y_off),
		Vector2(foot_r.x, foot_r_y + y_off),
		thickness * 1.3, thickness * 1.0, primary, outline
	)
	
	# 7. FRONT ARM（右腕：前面）
	var shoulder_r_y = shoulder_r.y
	var elbow_r_y = elbow_r.y
	var hand_r_y = hand_r.y
	_draw_tapered_limb(
		Vector2(shoulder_r.x, shoulder_r_y + y_off),
		Vector2(elbow_r.x, elbow_r_y + y_off),
		thickness * 1.5, thickness * 1.0, skin, outline
	)
	_draw_tapered_limb(
		Vector2(elbow_r.x, elbow_r_y + y_off),
		Vector2(hand_r.x, hand_r_y + y_off),
		thickness * 1.0, thickness * 0.7, skin, outline
	)
	
	# 8. HEAD + FACE（頭部＋表情）
	_draw_face(head_center, head_size, _expression, skin, outline, palette)
	
	# 9. HAIR（髪）
	_hair_draw(head_center, head_size, hair, thickness)
	
	# 10. ACCESSORIES（アクセサリ）
	_draw_accessory(fighter, head_center, head_size, secondary, thickness)
	
	# 11. ATTACK VFX（攻撃エフェクト：アクティブフレームのみ）
	if fighter.current_attack and not fighter.current_attack.empty():
		var ad = fighter.current_attack
		var elapsed = ad.get("_elapsed", 0)
		var startup = ad.get("_startup", 1)
		var active = ad.get("_active", 1)
		
		if elapsed > startup and elapsed <= startup + active:
			var attack_level = 0
			var state = fighter.state
			if state in [fighter.State.ATTACK_LP, fighter.State.ATTACK_LK]:
				attack_level = 0
			elif state in [fighter.State.ATTACK_MP, fighter.State.ATTACK_MK]:
				attack_level = 1
			elif state in [fighter.State.ATTACK_HP, fighter.State.ATTACK_HK]:
				attack_level = 2
			elif state in [fighter.State.DRIVE_IMPACT]:
				attack_level = 3
			elif state in [fighter.State.SUPER_ART]:
				attack_level = 4
			
			var vfx_pos = Vector2(hand_r.x * dir, hand_r_y + y_off)
			_draw_attack_vfx(vfx_pos, attack_level, facing, "")
	
	# 12. HIT FLASH（被弾フラッシュ）
	if hit_flash_timer > 0:
		var flash_alpha = hit_flash_intensity * 0.7 * (hit_flash_timer / 0.1)
		var flash_color = Color(1, 1, 1, flash_alpha)
		var flash_size = head_size * 2 + 10 * hit_flash_intensity
		draw_rect(Rect2(Vector2(-flash_size, -50), Vector2(flash_size * 2, 90)), flash_color)

func _calculate_pose(fighter, props: Dictionary) -> void:
	var state = fighter.state
	var hs = props.get("head_size", 12)
	var tl = props.get("torso_len", 30)
	var al = props.get("arm_len", 24)
	var ll = props.get("leg_len", 28)
	var sw = props.get("shoulder_width", 14)
	
	# 基本位置
	head_pos = Vector2(0, -tl - hs)
	neck_pos = Vector2(0, -tl)
	torso_top = Vector2(0, -tl)
	torso_bottom = Vector2(0, 0)
	
	# 状態別ポーズ
	match state:
		fighter.State.IDLE:
			_idle_pose(tl, al, ll, sw)
		fighter.State.WALK_FORWARD, fighter.State.WALK_BACKWARD:
			_walk_pose(tl, al, ll, sw)
		fighter.State.CROUCH:
			_crouch_pose(tl, al, ll, sw)
		fighter.State.JUMP_UP, fighter.State.JUMP_FORWARD, fighter.State.JUMP_BACKWARD:
			_jump_pose(tl, al, ll, sw)
		fighter.State.BLOCK_STAND:
			_block_pose(tl, al, ll, sw)
		fighter.State.BLOCK_CROUCH:
			_crouch_block_pose(tl, al, ll, sw)
		fighter.State.HITSTUN_STAND:
			_hitstun_pose(tl, al, ll, sw)
		fighter.State.HITSTUN_CROUCH:
			_crouch_hitstun_pose(tl, al, ll, sw)
		fighter.State.HITSTUN_AIR:
			_air_hitstun_pose(tl, al, ll, sw)
		fighter.State.KNOCKDOWN:
			_knockdown_pose(tl, al, ll, sw)
		fighter.State.ATTACK_LP, fighter.State.ATTACK_LK:
			_light_attack_pose(fighter, tl, al, ll, sw, state)
		fighter.State.ATTACK_MP, fighter.State.ATTACK_MK:
			_medium_attack_pose(fighter, tl, al, ll, sw, state)
		fighter.State.ATTACK_HP, fighter.State.ATTACK_HK:
			_heavy_attack_pose(fighter, tl, al, ll, sw, state)
		fighter.State.THROW:
			_throw_pose(tl, al, ll, sw)
		fighter.State.DRIVE_IMPACT:
			_drive_impact_pose(tl, al, ll, sw)
		fighter.State.DRIVE_PARRY:
			_parry_pose(tl, al, ll, sw)
		fighter.State.SUPER_ART:
			_super_pose(tl, al, ll, sw)
		_:
			_idle_pose(tl, al, ll, sw)

func _idle_pose(tl, al, ll, sw: float) -> void:
	shoulder_l = Vector2(-sw/2, -tl)
	shoulder_r = Vector2(sw/2, -tl)
	elbow_l = Vector2(-sw/2 - 3, -tl + al * 0.4)
	elbow_r = Vector2(sw/2 + 3, -tl + al * 0.4)
	hand_l = Vector2(-sw/2 - 5, -tl + al * 0.8)
	hand_r = Vector2(sw/2 + 5, -tl + al * 0.8)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.6)
	knee_r = Vector2(sw/3 + 2, ll * 0.6)
	foot_l = Vector2(-sw/3 - 4, ll)
	foot_r = Vector2(sw/3 + 4, ll)

func _walk_pose(tl, al, ll, sw: float) -> void:
	var walk_cycle = sin(anim_timer * 10.0)
	shoulder_l = Vector2(-sw/2, -tl)
	shoulder_r = Vector2(sw/2, -tl)
	elbow_l = Vector2(-sw/2 - 3 + walk_cycle * 3, -tl + al * 0.4)
	elbow_r = Vector2(sw/2 + 3 - walk_cycle * 3, -tl + al * 0.4)
	hand_l = Vector2(-sw/2 - 5 + walk_cycle * 5, -tl + al * 0.8)
	hand_r = Vector2(sw/2 + 5 - walk_cycle * 5, -tl + al * 0.8)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2 - walk_cycle * 3, ll * 0.6)
	knee_r = Vector2(sw/3 + 2 + walk_cycle * 3, ll * 0.6)
	foot_l = Vector2(-sw/3 - 4 - walk_cycle * 4, ll)
	foot_r = Vector2(sw/3 + 4 + walk_cycle * 4, ll)

func _crouch_pose(tl, al, ll, sw: float) -> void:
	var crouch_offset = tl * 0.3
	head_pos.y += crouch_offset
	torso_top.y += crouch_offset
	torso_bottom.y += crouch_offset
	shoulder_l = Vector2(-sw/2, -tl + crouch_offset)
	shoulder_r = Vector2(sw/2, -tl + crouch_offset)
	elbow_l = Vector2(-sw/2 - 4, -tl + al * 0.5 + crouch_offset)
	elbow_r = Vector2(sw/2 + 4, -tl + al * 0.5 + crouch_offset)
	hand_l = Vector2(-sw/2 - 6, -tl + al * 0.9 + crouch_offset)
	hand_r = Vector2(sw/2 + 6, -tl + al * 0.9 + crouch_offset)
	hip_l = Vector2(-sw/3, crouch_offset)
	hip_r = Vector2(sw/3, crouch_offset)
	knee_l = Vector2(-sw/3 - 3, ll * 0.4 + crouch_offset)
	knee_r = Vector2(sw/3 + 3, ll * 0.4 + crouch_offset)
	foot_l = Vector2(-sw/3 - 5, ll * 0.5 + crouch_offset)
	foot_r = Vector2(sw/3 + 5, ll * 0.5 + crouch_offset)

func _jump_pose(tl, al, ll, sw: float) -> void:
	shoulder_l = Vector2(-sw/2, -tl)
	shoulder_r = Vector2(sw/2, -tl)
	elbow_l = Vector2(-sw/2 - 5, -tl + al * 0.2)
	elbow_r = Vector2(sw/2 + 8, -tl + al * 0.1)
	hand_l = Vector2(-sw/2 - 8, -tl + al * 0.1)
	hand_r = Vector2(sw/2 + 10, -tl + al * 0.2)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3, -ll * 0.2)
	knee_r = Vector2(sw/3, -ll * 0.2)
	foot_l = Vector2(-sw/3, -ll * 0.5)
	foot_r = Vector2(sw/3, -ll * 0.5)

func _block_pose(tl, al, ll, sw: float) -> void:
	shoulder_l = Vector2(-sw/2, -tl)
	shoulder_r = Vector2(sw/2, -tl)
	elbow_l = Vector2(-sw/2 - 2, -tl + al * 0.4)
	elbow_r = Vector2(sw/2 + 8, -tl + al * 0.2)
	hand_l = Vector2(-sw/2 - 4, -tl + al * 0.7)
	hand_r = Vector2(sw/2 + 4, -tl + al * 0.2)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.6)
	knee_r = Vector2(sw/3 + 2, ll * 0.6)
	foot_l = Vector2(-sw/3 - 4, ll)
	foot_r = Vector2(sw/3 + 4, ll)

func _crouch_block_pose(tl, al, ll, sw: float) -> void:
	var crouch_offset = tl * 0.3
	head_pos.y += crouch_offset
	torso_top.y += crouch_offset
	torso_bottom.y += crouch_offset
	shoulder_l = Vector2(-sw/2, -tl + crouch_offset)
	shoulder_r = Vector2(sw/2, -tl + crouch_offset)
	elbow_l = Vector2(-sw/2 - 2, -tl + al * 0.5 + crouch_offset)
	elbow_r = Vector2(sw/2 + 6, -tl + al * 0.3 + crouch_offset)
	hand_l = Vector2(-sw/2 - 4, -tl + al * 0.7 + crouch_offset)
	hand_r = Vector2(sw/2 + 3, -tl + al * 0.3 + crouch_offset)
	hip_l = Vector2(-sw/3, crouch_offset)
	hip_r = Vector2(sw/3, crouch_offset)
	knee_l = Vector2(-sw/3 - 3, ll * 0.4 + crouch_offset)
	knee_r = Vector2(sw/3 + 3, ll * 0.4 + crouch_offset)
	foot_l = Vector2(-sw/3 - 5, ll * 0.5 + crouch_offset)
	foot_r = Vector2(sw/3 + 5, ll * 0.5 + crouch_offset)

func _hitstun_pose(tl, al, ll, sw: float) -> void:
	var shake = sin(anim_timer * 30.0) * 2
	shoulder_l = Vector2(-sw/2 + shake, -tl + 2)
	shoulder_r = Vector2(sw/2 + shake, -tl + 2)
	elbow_l = Vector2(-sw/2 - 5 + shake, -tl + al * 0.4)
	elbow_r = Vector2(sw/2 + 5 + shake, -tl + al * 0.4)
	hand_l = Vector2(-sw/2 - 8 + shake, -tl + al * 0.7)
	hand_r = Vector2(sw/2 + 8 + shake, -tl + al * 0.7)
	hip_l = Vector2(-sw/3 + shake, 0)
	hip_r = Vector2(sw/3 + shake, 0)
	knee_l = Vector2(-sw/3 - 2 + shake, ll * 0.65)
	knee_r = Vector2(sw/3 + 2 + shake, ll * 0.65)
	foot_l = Vector2(-sw/3 - 4 + shake, ll)
	foot_r = Vector2(sw/3 + 4 + shake, ll)

func _crouch_hitstun_pose(tl, al, ll, sw: float) -> void:
	var crouch_offset = tl * 0.3
	var shake = sin(anim_timer * 30.0) * 2
	head_pos.y += crouch_offset
	torso_top.y += crouch_offset
	torso_bottom.y += crouch_offset
	shoulder_l = Vector2(-sw/2 + shake, -tl + crouch_offset)
	shoulder_r = Vector2(sw/2 + shake, -tl + crouch_offset)
	elbow_l = Vector2(-sw/2 - 4 + shake, -tl + al * 0.5 + crouch_offset)
	elbow_r = Vector2(sw/2 + 4 + shake, -tl + al * 0.5 + crouch_offset)
	hand_l = Vector2(-sw/2 - 7 + shake, -tl + al * 0.8 + crouch_offset)
	hand_r = Vector2(sw/2 + 7 + shake, -tl + al * 0.8 + crouch_offset)
	hip_l = Vector2(-sw/3 + shake, crouch_offset)
	hip_r = Vector2(sw/3 + shake, crouch_offset)
	knee_l = Vector2(-sw/3 - 3 + shake, ll * 0.4 + crouch_offset)
	knee_r = Vector2(sw/3 + 3 + shake, ll * 0.4 + crouch_offset)
	foot_l = Vector2(-sw/3 - 5 + shake, ll * 0.5 + crouch_offset)
	foot_r = Vector2(sw/3 + 5 + shake, ll * 0.5 + crouch_offset)

func _air_hitstun_pose(tl, al, ll, sw: float) -> void:
	var spin = anim_timer * 10.0
	shoulder_l = Vector2(-sw/2 * cos(spin) - 5, -tl + 2)
	shoulder_r = Vector2(sw/2 * cos(spin) + 5, -tl + 2)
	elbow_l = Vector2(-10, 0)
	elbow_r = Vector2(10, 0)
	hand_l = Vector2(-15, 5)
	hand_r = Vector2(15, 5)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.3)
	knee_r = Vector2(sw/3 + 2, ll * 0.3)
	foot_l = Vector2(-sw/3 - 4, ll * 0.5)
	foot_r = Vector2(sw/3 + 4, ll * 0.5)

func _knockdown_pose(tl, al, ll, sw: float) -> void:
	head_pos = Vector2(-8, -tl + 5)
	torso_top = Vector2(-4, -tl + 8)
	torso_bottom = Vector2(0, 0)
	shoulder_l = Vector2(-sw/2 - 5, -tl + 10)
	shoulder_r = Vector2(sw/2, -tl + 5)
	elbow_l = Vector2(-15, -tl + al * 0.3 + 10)
	elbow_r = Vector2(sw/2 + 5, -tl + al * 0.3 + 5)
	hand_l = Vector2(-20, -tl + al * 0.6 + 10)
	hand_r = Vector2(15, -tl + al * 0.6 + 5)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 5, ll * 0.5)
	knee_r = Vector2(sw/3 + 5, ll * 0.5)
	foot_l = Vector2(-sw/3 - 8, ll)
	foot_r = Vector2(sw/3 + 8, ll)

func _get_attack_extension(fighter) -> float:
	# フレームベースで腕の伸長率を計算（0.0=通常, 1.0=最大伸長）
	var ad = fighter.current_attack
	if ad.empty() or not ad.get("_total", 0) > 0:
		return 0.0
	var elapsed = ad.get("_elapsed", 0)
	var startup = ad.get("_startup", 1)
	var active = ad.get("_active", 1)
	var recovery = ad.get("_recovery", 1)
	var total = ad.get("_total", startup + active + recovery)
	
	if elapsed <= startup:
		# 発生: 0→0.8 に徐々に伸長
		return 0.8 * (float(elapsed) / startup)
	elif elapsed <= startup + active:
		# アクティブ: 0.8→1.0 に最大まで伸長
		var active_progress = float(elapsed - startup) / active
		return 0.8 + 0.2 * active_progress
	else:
		# 回復: 1.0→0.0 に収束
		var recovery_progress = float(elapsed - startup - active) / recovery
		return max(0.0, 1.0 - recovery_progress)

func _light_attack_pose(fighter, tl, al, ll, sw: float, state) -> void:
	var extend = _get_attack_extension(fighter) * al * 0.6
	var is_punch = state == fighter.State.ATTACK_LP
	
	if is_punch:
		# ジャブ
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2, -tl)
		elbow_l = Vector2(-sw/2 - 3, -tl + al * 0.4)
		elbow_r = Vector2(sw/2 + 10, -tl + al * 0.2)
		hand_l = Vector2(-sw/2 - 5, -tl + al * 0.8)
		hand_r = Vector2(sw/2 + 8 + extend, -tl + al * 0.2)
	else:
		# ローキック
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2, -tl)
		elbow_l = Vector2(-sw/2 - 3, -tl + al * 0.4)
		elbow_r = Vector2(sw/2 + 3, -tl + al * 0.4)
		hand_l = Vector2(-sw/2 - 5, -tl + al * 0.8)
		hand_r = Vector2(sw/2 + 5, -tl + al * 0.8)
		# 蹴り
		knee_r = Vector2(sw/3 + 5, ll * 0.2)
		foot_r = Vector2(sw/3 + 8, ll * 0.1)
	
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.6)
	foot_l = Vector2(-sw/3 - 4, ll)

func _medium_attack_pose(fighter, tl, al, ll, sw: float, state) -> void:
	var extend = _get_attack_extension(fighter) * al * 0.6
	var is_punch = state == fighter.State.ATTACK_MP
	
	if is_punch:
		# ストレート
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2, -tl)
		elbow_l = Vector2(-sw/2 - 3, -tl + al * 0.4)
		elbow_r = Vector2(sw/2 + 10 + extend, -tl + al * 0.1)
		hand_l = Vector2(-sw/2 - 5, -tl + al * 0.8)
		hand_r = Vector2(sw/2 + 12 + extend, -tl + al * 0.1)
	else:
		# ミドルキック
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2, -tl)
		elbow_l = Vector2(-sw/2 - 5, -tl + al * 0.3)
		elbow_r = Vector2(sw/2 + 3, -tl + al * 0.4)
		hand_l = Vector2(-sw/2 - 8, -tl + al * 0.6)
		hand_r = Vector2(sw/2 + 5, -tl + al * 0.8)
		# ハイキック
		knee_r = Vector2(sw/3 + 3, -ll * 0.1)
		foot_r = Vector2(sw/3 + 8 + extend * 0.3, -ll * 0.2)
	
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.6)
	foot_l = Vector2(-sw/3 - 4, ll)

func _heavy_attack_pose(fighter, tl, al, ll, sw: float, state) -> void:
	var extend = _get_attack_extension(fighter) * al * 0.6
	var is_punch = state == fighter.State.ATTACK_HP
	
	if is_punch:
		# 強パンチ (フック)
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2, -tl)
		elbow_l = Vector2(-sw/2 - 3, -tl + al * 0.4)
		elbow_r = Vector2(sw/2 - 2 + extend * 0.5, -tl + al * 0.2)
		hand_l = Vector2(-sw/2 - 5, -tl + al * 0.8)
		hand_r = Vector2(sw/2 + 5 + extend, -tl + al * 0.3)
	else:
		# 強キック (回し蹴り)
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2, -tl)
		elbow_l = Vector2(-sw/2 - 5, -tl + al * 0.3)
		elbow_r = Vector2(sw/2 + 3, -tl + al * 0.4)
		hand_l = Vector2(-sw/2 - 8, -tl + al * 0.6)
		hand_r = Vector2(sw/2 + 5, -tl + al * 0.8)
		# 強烈な回し蹴り
		knee_r = Vector2(sw/3 + 10, 0)
		foot_r = Vector2(sw/3 + 15 + extend * 0.5, -ll * 0.1)
	
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.6)
	foot_l = Vector2(-sw/3 - 4, ll)

func _throw_pose(tl, al, ll, sw: float) -> void:
	# 投げモーション
	shoulder_l = Vector2(-sw/2, -tl)
	shoulder_r = Vector2(sw/2 + 10, -tl)
	elbow_l = Vector2(-sw/2 - 3, -tl + al * 0.4)
	elbow_r = Vector2(sw/2 + 8, -tl + al * 0.3)
	hand_l = Vector2(-sw/2 - 5, -tl + al * 0.8)
	hand_r = Vector2(sw/2 + 12, -tl + al * 0.5)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.6)
	knee_r = Vector2(sw/3 + 5, ll * 0.5)
	foot_l = Vector2(-sw/3 - 4, ll)
	foot_r = Vector2(sw/3 + 8, ll)

func _drive_impact_pose(tl, al, ll, sw: float) -> void:
	# 溜めポーズ→突き出し
	var charge_phase = anim_timer < 0.2
	if charge_phase:
		# 溜め
		shoulder_l = Vector2(-sw/2 - 3, -tl)
		shoulder_r = Vector2(sw/2 + 3, -tl)
		elbow_l = Vector2(-sw/2 - 8, -tl + al * 0.5)
		elbow_r = Vector2(sw/2 + 10, -tl + al * 0.5)
		hand_l = Vector2(-sw/2 - 5, -tl + al * 0.9)
		hand_r = Vector2(sw/2 + 8, -tl + al * 0.9)
		# 少し沈み込む
		var crouch = tl * 0.15
		head_pos.y += crouch
		torso_top.y += crouch
		torso_bottom.y += crouch
	else:
		# 突き出し
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2 + 15, -tl)
		elbow_l = Vector2(-sw/2 - 3, -tl + al * 0.4)
		elbow_r = Vector2(sw/2 + 18, -tl + al * 0.3)
		hand_l = Vector2(-sw/2 - 5, -tl + al * 0.8)
		hand_r = Vector2(sw/2 + 25, -tl + al * 0.3)
	
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 3, ll * 0.65)
	knee_r = Vector2(sw/3 + 3, ll * 0.65)
	foot_l = Vector2(-sw/3 - 5, ll)
	foot_r = Vector2(sw/3 + 5, ll)

func _parry_pose(tl, al, ll, sw: float) -> void:
	# パーリーポーズ
	shoulder_l = Vector2(-sw/2, -tl)
	shoulder_r = Vector2(sw/2, -tl)
	elbow_l = Vector2(-sw/2 - 2, -tl + al * 0.3)
	elbow_r = Vector2(sw/2 + 2, -tl + al * 0.3)
	hand_l = Vector2(-sw/2 + 2, -tl + al * 0.3)
	hand_r = Vector2(sw/2 - 2, -tl + al * 0.3)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.55)
	knee_r = Vector2(sw/3 + 2, ll * 0.55)
	foot_l = Vector2(-sw/3 - 4, ll)
	foot_r = Vector2(sw/3 + 4, ll)

func _super_pose(tl, al, ll, sw: float) -> void:
	# スーパー発動ポーズ
	var power = min(1.0, anim_timer * 5.0)
	shoulder_l = Vector2(-sw/2 - 3 * power, -tl + 2 * power)
	shoulder_r = Vector2(sw/2 + 3 * power, -tl + 2 * power)
	elbow_l = Vector2(-sw/2 - 5 * power, -tl + al * 0.3)
	elbow_r = Vector2(sw/2 + 5 * power, -tl + al * 0.3)
	hand_l = Vector2(-sw/2 - 5, -tl + al * 0.6)
	hand_r = Vector2(sw/2 + 10, -tl + al * 0.1)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.55)
	knee_r = Vector2(sw/3 + 2, ll * 0.55)
	foot_l = Vector2(-sw/3 - 4, ll)
	foot_r = Vector2(sw/3 + 4, ll)

# ---- 髪の描画（キャラ差別化） ----
func _hair_draw(head_pos: Vector2, head_size: float, hair_color: Color, thickness: float) -> void:
	if not get_parent() is KinematicBody2D:
		return
	var fighter = get_parent() as KinematicBody2D
	if not fighter.char_data:
		return
	var name = fighter.char_data.get("name", "")
	
	match name:
		"Kenjin":
			# 短髪（リーゼント風）
			draw_arc(head_pos + Vector2(0, -head_size * 0.3), head_size * 0.9, PI * 0.8, PI * 2.2, 8, hair_color, thickness)
			draw_line(head_pos + Vector2(0, -head_size * 0.7), head_pos + Vector2(0, -head_size * 1.1), hair_color, thickness * 0.8)
		"Mizuki":
			# ロングヘア（ツインテール）
			draw_arc(head_pos + Vector2(0, -head_size * 0.2), head_size * 0.85, PI, 2 * PI, 8, hair_color, thickness)
			draw_line(head_pos + Vector2(-head_size * 0.4, -head_size * 0.3), head_pos + Vector2(-head_size * 0.5, head_size * 0.8), hair_color, thickness * 0.7)
			draw_line(head_pos + Vector2(head_size * 0.4, -head_size * 0.3), head_pos + Vector2(head_size * 0.5, head_size * 0.8), hair_color, thickness * 0.7)
		"Gorilla":
			# モヒカン
			draw_line(head_pos + Vector2(0, -head_size * 0.6), head_pos + Vector2(0, -head_size * 1.4), hair_color, thickness * 1.5)
			draw_line(head_pos + Vector2(-3, -head_size * 0.5), head_pos + Vector2(-3, -head_size * 1.2), hair_color, thickness)
			draw_line(head_pos + Vector2(3, -head_size * 0.5), head_pos + Vector2(3, -head_size * 1.2), hair_color, thickness)
		"Shadow":
			# 忍者ヘア（後ろ束ね）
			draw_arc(head_pos + Vector2(0, -head_size * 0.2), head_size * 0.8, PI, 2 * PI, 8, hair_color, thickness)
			draw_line(head_pos + Vector2(0, -head_size * 0.3), head_pos + Vector2(0, head_size * 0.6), hair_color, thickness * 0.6)
		"Blaze":
			# 逆立った炎髪
			var flicker = sin(anim_timer * 10.0) * 2
			draw_line(head_pos + Vector2(-head_size * 0.4, -head_size * 0.5), head_pos + Vector2(-head_size * 0.3, -head_size * 1.2 + flicker), hair_color, thickness)
			draw_line(head_pos + Vector2(0, -head_size * 0.5), head_pos + Vector2(0, -head_size * 1.4 + flicker), hair_color, thickness)
			draw_line(head_pos + Vector2(head_size * 0.4, -head_size * 0.5), head_pos + Vector2(head_size * 0.3, -head_size * 1.2 + flicker), hair_color, thickness)
		"Crystal":
			# ショートヘア
			draw_arc(head_pos + Vector2(0, -head_size * 0.3), head_size * 0.85, PI, 2 * PI, 8, hair_color, thickness)
		"Viper":
			# 長めのストレート
			draw_arc(head_pos + Vector2(0, -head_size * 0.2), head_size * 0.8, PI, 2 * PI, 8, hair_color, thickness)
			draw_line(head_pos + Vector2(-head_size * 0.3, -head_size * 0.2), head_pos + Vector2(-head_size * 0.4, head_size * 0.5), hair_color, thickness * 0.6)
			draw_line(head_pos + Vector2(head_size * 0.3, -head_size * 0.2), head_pos + Vector2(head_size * 0.4, head_size * 0.5), hair_color, thickness * 0.6)
		"Titan":
			# ハゲ（ツルツル）
			draw_arc(head_pos + Vector2(0, -head_size * 0.15), head_size * 0.75, PI * 1.2, PI * 1.8, 6, hair_color, thickness * 0.5)
		"Wind":
			# ふわっとした髪
			draw_arc(head_pos + Vector2(0, -head_size * 0.3), head_size * 1.0, PI, 2 * PI, 10, hair_color, thickness * 0.8)
		"Thunder":
			# トゲトゲ髪
			for i in range(5):
				var angle = -PI * 0.5 + (i - 2) * 0.3
				var tip = head_pos + Vector2(cos(angle), sin(angle)) * head_size * 1.3
				draw_line(head_pos + Vector2(cos(angle), sin(angle)) * head_size * 0.6, tip, hair_color, thickness * 0.7)
		"Bone":
			# 総髪
			draw_arc(head_pos + Vector2(0, -head_size * 0.2), head_size * 0.8, PI, 2 * PI, 8, hair_color, thickness)
		"Psycho":
			# 逆立った髪
			var psycho_sway = sin(anim_timer * 5.0) * 2
			for i in range(3):
				var x = (i - 1) * head_size * 0.3
				draw_line(head_pos + Vector2(x, -head_size * 0.4), head_pos + Vector2(x + psycho_sway, -head_size * 1.2), hair_color, thickness * 0.7)
		"Metal":
			# 角刈り
			draw_arc(head_pos + Vector2(0, -head_size * 0.15), head_size * 0.9, PI * 0.8, PI * 2.2, 8, hair_color, thickness * 1.2)
		"Flame":
			# 燃える髪
			var flame = sin(anim_timer * 12.0) * 3
			draw_line(head_pos + Vector2(-head_size * 0.4, -head_size * 0.4), head_pos + Vector2(-head_size * 0.3, -head_size * 1.3 + flame), hair_color, thickness * 0.8)
			draw_line(head_pos + Vector2(0, -head_size * 0.4), head_pos + Vector2(0, -head_size * 1.5 + flame), hair_color, thickness * 0.8)
			draw_line(head_pos + Vector2(head_size * 0.4, -head_size * 0.4), head_pos + Vector2(head_size * 0.3, -head_size * 1.3 + flame), hair_color, thickness * 0.8)
		"Frost":
			# 氷の髪
			draw_arc(head_pos + Vector2(0, -head_size * 0.3), head_size * 0.9, PI, 2 * PI, 10, hair_color, thickness)
		"Storm":
			# 乱れた髪
			var storm_sway = sin(anim_timer * 6.0) * 4
			draw_arc(head_pos + Vector2(0, -head_size * 0.2), head_size * 0.85, PI, 2 * PI, 8, hair_color, thickness)
			draw_line(head_pos + Vector2(head_size * 0.3, -head_size * 0.3), head_pos + Vector2(head_size * 0.6 + storm_sway, -head_size * 1.0), hair_color, thickness * 0.6)
		"Nova":
			# 光の様な髪
			var nova_glow = sin(anim_timer * 8.0) * 2
			draw_arc(head_pos + Vector2(0, -head_size * 0.3), head_size * 1.0, PI, 2 * PI, 10, Color(hair_color.r, hair_color.g, hair_color.b, 0.7), thickness)
			draw_line(head_pos + Vector2(0, -head_size * 0.5), head_pos + Vector2(nova_glow, -head_size * 1.3), hair_color, thickness)
		"Earth":
			# 短髪
			draw_arc(head_pos + Vector2(0, -head_size * 0.25), head_size * 0.8, PI, 2 * PI, 8, hair_color, thickness)
		"Spirit":
			# 幽霊の様な髪
			var spirit_sway = sin(anim_timer * 3.0) * 3
			draw_arc(head_pos + Vector2(0, -head_size * 0.2), head_size * 0.9, PI, 2 * PI, 10, Color(hair_color.r, hair_color.g, hair_color.b, 0.6), thickness)
			draw_line(head_pos + Vector2(-head_size * 0.3, -head_size * 0.3), head_pos + Vector2(-head_size * 0.5 + spirit_sway, head_size * 0.5), Color(hair_color.r, hair_color.g, hair_color.b, 0.4), thickness * 0.6)
			draw_line(head_pos + Vector2(head_size * 0.3, -head_size * 0.3), head_pos + Vector2(head_size * 0.5 + spirit_sway, head_size * 0.5), Color(hair_color.r, hair_color.g, hair_color.b, 0.4), thickness * 0.6)
		"Chaos":
			# カラフルな髪
			var chaos_time = anim_timer * 5.0
			for i in range(4):
				var x = (i - 1.5) * head_size * 0.25
				var sway = sin(chaos_time + i) * 4
				var c = Color(fmod(i * 0.4 + 0.1, 1.0), fmod(i * 0.3 + 0.5, 1.0), fmod(i * 0.6, 1.0), 0.8)
				draw_line(head_pos + Vector2(x, -head_size * 0.4), head_pos + Vector2(x + sway, -head_size * 1.2), c, thickness * 0.7)
		_:
			# デフォルト髪
			draw_arc(head_pos + Vector2(0, -head_size * 0.3), head_size * 0.8, PI, 2 * PI, 8, hair_color, thickness)

# ---- アクセサリ描画 ----
func _draw_accessory(fighter, head_pos: Vector2, head_size: float, accent_color: Color, thickness: float) -> void:
	if not fighter.char_data:
		return
	var name = fighter.char_data.get("name", "")
	
	match name:
		"Kenjin":
			# 鉢巻
			draw_line(
				head_pos + Vector2(-head_size * 0.9, -head_size * 0.1),
				head_pos + Vector2(head_size * 0.9, -head_size * 0.1),
				accent_color, thickness
			)
		"Mizuki":
			# 髪飾り (左右)
			draw_circle(head_pos + Vector2(-head_size * 0.7, -head_size * 0.5), 3, accent_color)
			draw_circle(head_pos + Vector2(head_size * 0.7, -head_size * 0.5), 3, accent_color)
		"Gorilla":
			# 太い首
			draw_line(
				Vector2(-head_size * 0.5, -head_size - 2),
				Vector2(-head_size * 0.5, -head_size + 4),
				accent_color, thickness * 1.5
			)
		"Shadow":
			# 忍者装束 (頭に印)
			draw_circle(head_pos + Vector2(0, -head_size * 0.6), 2, Color(0.8, 0, 0))
		"Blaze":
			# 炎のオーラ (簡易)
			draw_arc(head_pos, head_size * 1.5, 0, 2 * PI, 16, accent_color, 1)
		"Titan":
			# 角
			draw_line(head_pos + Vector2(-5, -head_size), head_pos + Vector2(-8, -head_size - 8), accent_color, thickness * 1.2)
			draw_line(head_pos + Vector2(5, -head_size), head_pos + Vector2(8, -head_size - 8), accent_color, thickness * 1.2)
		"Thunder":
			# 稲妻マーク
			draw_line(head_pos + Vector2(0, -head_size * 0.8), head_pos + Vector2(5, -head_size * 0.3), accent_color, thickness * 0.7)
		"Metal":
			# 兜の鍬形
			draw_line(head_pos + Vector2(-head_size * 0.6, -head_size * 1.1), head_pos + Vector2(-head_size * 0.3, -head_size * 0.8), accent_color, thickness)
			draw_line(head_pos + Vector2(head_size * 0.6, -head_size * 1.1), head_pos + Vector2(head_size * 0.3, -head_size * 0.8), accent_color, thickness)
		"Nova":
			# 光輪
			draw_circle(head_pos, head_size * 1.3, Color(1, 1, 0, 0.3))
		"Spirit":
			# 後光
			draw_circle(head_pos, head_size * 1.4, Color(0.7, 0.5, 1.0, 0.2))
		"Viper":
			# 蛇の目
			draw_circle(head_pos + Vector2(0, -head_size * 0.1), 3, Color(0.9, 0.9, 0.0, 0.8))
			draw_line(head_pos + Vector2(0, -head_size * 0.1), head_pos + Vector2(0, -head_size * 1.0), Color(0.2, 0.7, 0.1), thickness * 0.8)
		"Crystal":
			# クリスタルの輝き
			draw_line(head_pos + Vector2(-head_size * 0.5, -head_size * 0.8), head_pos + Vector2(head_size * 0.5, -head_size * 0.2), Color(0.5, 0.8, 1.0, 0.6), thickness)
			draw_line(head_pos + Vector2(-head_size * 0.3, -head_size * 0.2), head_pos + Vector2(head_size * 0.3, -head_size * 0.8), Color(0.5, 0.8, 1.0, 0.6), thickness)
		"Wind":
			# 風のリボン
			var wind_sway = sin(anim_timer * 4.0) * 3
			draw_line(head_pos + Vector2(head_size * 0.5, -head_size * 0.3), head_pos + Vector2(head_size * 0.8 + wind_sway, head_size * 0.5), accent_color, thickness * 0.8)
			draw_circle(head_pos + Vector2(head_size * 0.8 + wind_sway, head_size * 0.5), 2, accent_color)
		"Frost":
			# 氷の冠
			draw_line(head_pos + Vector2(-head_size * 0.6, -head_size * 0.9), head_pos + Vector2(0, -head_size * 1.4), Color(0.6, 0.9, 1.0, 0.8), thickness * 0.7)
			draw_line(head_pos + Vector2(0, -head_size * 1.4), head_pos + Vector2(head_size * 0.6, -head_size * 0.9), Color(0.6, 0.9, 1.0, 0.8), thickness * 0.7)
		"Storm":
			# 雲の冠
			draw_arc(head_pos + Vector2(0, -head_size * 1.1), head_size * 0.6, PI, 2 * PI, 8, Color(0.5, 0.6, 0.7, 0.6), thickness)
			draw_circle(head_pos + Vector2(-head_size * 0.3, -head_size * 1.2), 4, Color(0.5, 0.6, 0.7, 0.4))
			draw_circle(head_pos + Vector2(head_size * 0.3, -head_size * 1.2), 4, Color(0.5, 0.6, 0.7, 0.4))
		"Earth":
			# 岩の肩パッド
			draw_circle(head_pos + Vector2(-head_size * 0.8, -head_size * 0.1), 4, Color(0.5, 0.35, 0.2, 0.8))
			draw_circle(head_pos + Vector2(head_size * 0.8, -head_size * 0.1), 4, Color(0.5, 0.35, 0.2, 0.8))
		"Bone":
			# 骨のヘアピン
			draw_line(head_pos + Vector2(-head_size * 0.3, -head_size * 0.8), head_pos + Vector2(0, -head_size * 1.4), Color(0.9, 0.85, 0.7), thickness)
			draw_circle(head_pos + Vector2(0, -head_size * 1.4), 3, Color(0.9, 0.85, 0.7))
		"Psycho":
			# 第三の目
			draw_circle(head_pos + Vector2(0, -head_size * 0.1), 3, Color(0.8, 0.2, 0.8, 0.9))
			draw_arc(head_pos + Vector2(0, -head_size * 0.1), 5, 0, 2 * PI, 8, Color(0.8, 0.2, 0.8, 0.5), 1)
		"Flame":
			# 燃えさかる髪
			var flame_flicker = sin(anim_timer * 15.0) * 2
			draw_line(head_pos + Vector2(-head_size * 0.4, -head_size * 0.9), head_pos + Vector2(-head_size * 0.3 + flame_flicker, -head_size * 1.5), Color(1.0, 0.4, 0.0, 0.7), thickness * 0.8)
			draw_line(head_pos + Vector2(0, -head_size * 0.9), head_pos + Vector2(flame_flicker, -head_size * 1.6), Color(1.0, 0.6, 0.0, 0.7), thickness * 0.8)
			draw_line(head_pos + Vector2(head_size * 0.4, -head_size * 0.9), head_pos + Vector2(head_size * 0.3 + flame_flicker, -head_size * 1.5), Color(1.0, 0.4, 0.0, 0.7), thickness * 0.8)
		"Chaos":
			# 歪んだ輪
			var chaos_angle = anim_timer * 3.0
			for i in range(3):
				var a = chaos_angle + i * PI * 2 / 3
				var offset = Vector2(cos(a), sin(a)) * head_size * 0.5
				draw_circle(head_pos + offset, 3, Color(fmod(i * 0.5, 1.0), fmod(i * 0.3 + 0.5, 1.0), fmod(i * 0.7, 1.0), 0.8))

func hit_flash(intensity: float = 1.0) -> void:
	hit_flash_timer = 0.1
	hit_flash_intensity = intensity

# ============================================================
# NEW: ボディパーツ描画関数（有彩色テーパードポリゴン）
# ============================================================

func _draw_tapered_limb(start: Vector2, end: Vector2, width_start: float, width_end: float,
						color: Color, outline: Color = Color(0, 0, 0)) -> void:
	"""四肢をテーパードポリゴン＋輪郭線で描画"""
	if start.distance_to(end) < 1:
		return
	var dir = (end - start).normalized()
	var perp = Vector2(-dir.y, dir.x)
	
	var poly = PoolVector2Array([
		start + perp * width_start * 0.5,
		start - perp * width_start * 0.5,
		end - perp * width_end * 0.5,
		end + perp * width_end * 0.5,
	])
	draw_colored_polygon(poly, color)
	
	# 輪郭線
	draw_line(poly[0], poly[1], outline, 1.5)
	draw_line(poly[1], poly[2], outline, 1.5)
	draw_line(poly[2], poly[3], outline, 1.5)
	draw_line(poly[3], poly[0], outline, 1.5)
	
	# 関節の小さな円
	if width_end > 2:
		draw_circle(end, width_end * 0.3, color)
		draw_arc(end, width_end * 0.3, 0, 2 * PI, 8, outline, 1.0)


func _draw_torso_polygon(top: Vector2, bottom: Vector2, shoulder_w: float, waist_w: float,
						 y_off: float, color: Color, outline: Color,
						 muscle_def: float = 0.0) -> void:
	"""胴体を台形ポリゴンで描画（肩幅→ウエスト幅のテーパー）"""
	var top_y = top.y + y_off
	var bot_y = bottom.y + y_off
	
	var poly = PoolVector2Array([
		Vector2(-shoulder_w * 0.5, top_y),
		Vector2(shoulder_w * 0.5, top_y),
		Vector2(waist_w * 0.5, bot_y),
		Vector2(-waist_w * 0.5, bot_y),
	])
	draw_colored_polygon(poly, color)
	
	# 輪郭線
	draw_line(poly[0], poly[1], outline, 1.5)
	draw_line(poly[1], poly[2], outline, 1.5)
	draw_line(poly[2], poly[3], outline, 1.5)
	draw_line(poly[3], poly[0], outline, 1.5)
	
	# 筋肉のライン（muscle_definition > 0）
	if muscle_def > 0.1:
		var mid_y = (top_y + bot_y) / 2
		var chest_alpha = min(1.0, muscle_def * 2)
		# 胸筋ライン
		draw_line(Vector2(-shoulder_w * 0.15, mid_y - 3),
				  Vector2(0, mid_y - 5), Color(0, 0, 0, 0.3 * chest_alpha), 1.0)
		draw_line(Vector2(shoulder_w * 0.15, mid_y - 3),
				  Vector2(0, mid_y - 5), Color(0, 0, 0, 0.3 * chest_alpha), 1.0)
		# 腹筋ライン（定義が高い場合のみ）
		if muscle_def > 0.5:
			draw_line(Vector2(0, mid_y + 2), Vector2(0, bot_y - 3),
					  Color(0, 0, 0, 0.2 * chest_alpha), 1.0)


func _draw_neck(head_center: Vector2, torso_top: Vector2, head_size: float,
				skin_color: Color, outline: Color) -> void:
	"""首を台形で描画"""
	var neck_top = head_center.y + head_size * 0.5
	var neck_bot = torso_top.y
	
	var poly = PoolVector2Array([
		Vector2(-4, neck_top),
		Vector2(4, neck_top),
		Vector2(torso_top.x + 6, neck_bot),
		Vector2(torso_top.x - 6, neck_bot),
	])
	draw_colored_polygon(poly, skin_color)
	
	# 側面の輪郭線
	draw_line(poly[0], poly[3], outline, 1.0)
	draw_line(poly[1], poly[2], outline, 1.0)


# ============================================================
# NEW: 表情システム
# ============================================================

func _update_expression(fighter) -> void:
	"""ファイターの状態に応じて表情を更新"""
	match fighter.state:
		fighter.State.IDLE, fighter.State.WALK_FORWARD, fighter.State.WALK_BACKWARD:
			_expression = {"eyebrow": "normal", "eye": "open", "mouth": "neutral"}
		fighter.State.ATTACK_LP, fighter.State.ATTACK_MP, fighter.State.ATTACK_HP:
			_expression = {"eyebrow": "angry", "eye": "half", "mouth": "grimace"}
		fighter.State.ATTACK_LK, fighter.State.ATTACK_MK, fighter.State.ATTACK_HK:
			_expression = {"eyebrow": "angry", "eye": "half", "mouth": "open"}
		fighter.State.HITSTUN_STAND, fighter.State.HITSTUN_CROUCH:
			_expression = {"eyebrow": "pained", "eye": "closed", "mouth": "open"}
		fighter.State.HITSTUN_AIR:
			_expression = {"eyebrow": "pained", "eye": "x", "mouth": "open"}
		fighter.State.KNOCKDOWN:
			_expression = {"eyebrow": "pained", "eye": "x", "mouth": "open"}
		fighter.State.BLOCK_STAND, fighter.State.BLOCK_CROUCH:
			_expression = {"eyebrow": "normal", "eye": "half", "mouth": "line"}
		fighter.State.JUMP_UP, fighter.State.JUMP_FORWARD, fighter.State.JUMP_BACKWARD:
			_expression = {"eyebrow": "raised", "eye": "open", "mouth": "o"}
		fighter.State.DRIVE_IMPACT:
			_expression = {"eyebrow": "angry", "eye": "wide", "mouth": "grimace"}
		fighter.State.DRIVE_PARRY:
			_expression = {"eyebrow": "normal", "eye": "half", "mouth": "line"}
		fighter.State.SUPER_ART:
			_expression = {"eyebrow": "angry", "eye": "wide", "mouth": "open"}
		_:
			_expression = {"eyebrow": "normal", "eye": "open", "mouth": "neutral"}


func _draw_face(center: Vector2, size: float, expr: Dictionary,
				skin_color: Color, outline: Color, colors: Dictionary) -> void:
	"""顔全体を描画（頭部＋目＋眉＋口）"""
	var eye_color = colors.get("eye", Color(1, 1, 1))
	var pupil_color = colors.get("eye_pupil", Color(0, 0, 0))
	
	# 顔の形状（楕円ポリゴン）
	var segments = 12
	var face_points = PoolVector2Array()
	for i in range(segments):
		var angle = i * 2 * PI / segments - PI / 2
		var rx = size * (1.0 - 0.15 * abs(sin(angle)))
		var ry = size * (1.0 - 0.1 * abs(cos(angle)))
		# 顎をやや尖らせる
		if angle > PI * 0.1 and angle < PI * 0.9:
			ry *= 0.88
		face_points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	
	# 顔の塗りつぶし
	draw_colored_polygon(face_points, skin_color)
	
	# 顔の輪郭線
	for i in range(segments):
		draw_line(face_points[i], face_points[(i + 1) % segments], outline, 1.5)
	
	# 目
	_draw_eyes(center, size, expr, eye_color, pupil_color, outline)
	
	# 眉
	_draw_eyebrows(center, size, expr, outline)
	
	# 口
	_draw_mouth(center, size, expr, outline)


func _draw_eyes(center: Vector2, size: float, expr: Dictionary,
				eye_color: Color, pupil_color: Color, outline: Color) -> void:
	var eye_w = size * 0.35
	var eye_h = size * 0.22
	var eye_y = center.y - size * 0.05
	
	for side in [-1, 1]:
		var ex = center.x + side * size * 0.22
		
		match expr.eye:
			"open":
				# 見開き
				draw_rect(Rect2(ex - eye_w / 2, eye_y - eye_h / 2, eye_w, eye_h), eye_color)
				draw_rect(Rect2(ex - eye_w / 2, eye_y - eye_h / 2, eye_w, eye_h), outline, false, 1.0)
				draw_circle(Vector2(ex + side * 1, eye_y), eye_w * 0.3, pupil_color)
			"half":
				# 半目
				draw_rect(Rect2(ex - eye_w / 2, eye_y, eye_w, eye_h / 2), eye_color)
				draw_line(Vector2(ex - eye_w / 2, eye_y), Vector2(ex + eye_w / 2, eye_y), outline, 1.5)
			"wide":
				# 大きく見開き
				var w = eye_w * 1.2
				var h = eye_h * 1.2
				draw_rect(Rect2(ex - w / 2, eye_y - h / 2, w, h), eye_color)
				draw_rect(Rect2(ex - w / 2, eye_y - h / 2, w, h), outline, false, 1.0)
				draw_circle(Vector2(ex + side * 1, eye_y), eye_w * 0.35, pupil_color)
			"closed":
				# 閉じ目（線）
				draw_line(Vector2(ex - eye_w / 2, eye_y), Vector2(ex + eye_w / 2, eye_y), outline, 2.0)
			"x":
				# ✕目（気絶/KO）
				draw_line(Vector2(ex - eye_w / 2, eye_y - eye_h / 2),
						  Vector2(ex + eye_w / 2, eye_y + eye_h / 2), outline, 2.0)
				draw_line(Vector2(ex - eye_w / 2, eye_y + eye_h / 2),
						  Vector2(ex + eye_w / 2, eye_y - eye_h / 2), outline, 2.0)


func _draw_eyebrows(center: Vector2, size: float, expr: Dictionary, outline: Color) -> void:
	var brow_y = center.y - size * 0.45
	for side in [-1, 1]:
		var bx = center.x + side * size * 0.22
		match expr.eyebrow:
			"normal":
				draw_line(Vector2(bx - 4, brow_y), Vector2(bx + 4, brow_y), outline, 2.0)
			"angry":
				draw_line(Vector2(bx - 4, brow_y + 2), Vector2(bx + 4, brow_y - 2), outline, 2.5)
			"raised":
				draw_line(Vector2(bx - 4, brow_y - 2), Vector2(bx + 4, brow_y - 3), outline, 2.0)
			"pained":
				draw_line(Vector2(bx - 4, brow_y - 3), Vector2(bx + 4, brow_y + 1), outline, 2.0)
			"sad":
				draw_line(Vector2(bx - 4, brow_y), Vector2(bx + 4, brow_y + 2), outline, 2.0)


func _draw_mouth(center: Vector2, size: float, expr: Dictionary, outline: Color) -> void:
	var mouth_y = center.y + size * 0.35
	var mouth_w = size * 0.3
	match expr.mouth:
		"neutral":
			draw_line(Vector2(center.x - mouth_w / 2, mouth_y),
					  Vector2(center.x + mouth_w / 2, mouth_y), outline, 1.5)
		"smile":
			draw_arc(Vector2(center.x, mouth_y + 1), mouth_w * 0.6, 0.1, PI - 0.1, 6, outline, 1.5)
		"grimace":
			draw_line(Vector2(center.x - mouth_w / 2, mouth_y - 1),
					  Vector2(center.x, mouth_y + 1), outline, 2.0)
			draw_line(Vector2(center.x, mouth_y + 1),
					  Vector2(center.x + mouth_w / 2, mouth_y - 1), outline, 2.0)
		"open":
			draw_circle(Vector2(center.x, mouth_y + 1), 3, Color(0.15, 0.05, 0.05))
			draw_arc(Vector2(center.x, mouth_y + 1), 3, 0, PI, 6, outline, 1.5)
		"o":
			draw_circle(Vector2(center.x, mouth_y), 2.5, Color(0.15, 0.05, 0.05))
			draw_arc(Vector2(center.x, mouth_y), 2.5, 0, 2 * PI, 8, outline, 1.0)
		"line":
			draw_line(Vector2(center.x - 3, mouth_y), Vector2(center.x + 3, mouth_y), outline, 2.5)


# ============================================================
# NEW: コスチューム描画
# ============================================================

func _draw_costume(fighter, props: Dictionary, palette: Dictionary, y_off: float) -> void:
	"""キャラクター衣装を描画"""
	var visuals = fighter.char_data.get("visuals", {})
	var costume = visuals.get("costume", {})
	var costume_type = costume.get("type", "gi")
	var body_color = palette.get("primary", Color(1, 1, 1))
	var acc_color = palette.get("secondary", Color(1, 1, 1))
	var outline = palette.get("outline", Color(0, 0, 0))
	var tl = props.get("torso_len", 30)
	var sw = props.get("shoulder_width", 14)
	var thickness = props.get("thickness", 3)
	
	var top = Vector2(0, -tl).y + y_off
	var bot = Vector2(0, 0).y + y_off
	var waist_w = sw * 0.65
	
	match costume_type:
		"gi":
			# 空手道着
			var gi_poly = PoolVector2Array([
				Vector2(-sw * 0.48, top),
				Vector2(sw * 0.48, top),
				Vector2(waist_w * 0.5, bot),
				Vector2(-waist_w * 0.5, bot),
			])
			draw_colored_polygon(gi_poly, Color(0.92, 0.92, 0.88))
			draw_line(gi_poly[0], gi_poly[1], outline, 1.5)
			draw_line(gi_poly[1], gi_poly[2], outline, 1.5)
			draw_line(gi_poly[2], gi_poly[3], outline, 1.5)
			draw_line(gi_poly[3], gi_poly[0], outline, 1.5)
			# Vネック
			draw_line(Vector2(0, top + 2), Vector2(-sw * 0.15, top + 8), outline, 1.5)
			draw_line(Vector2(0, top + 2), Vector2(sw * 0.15, top + 8), outline, 1.5)
			# 帯
			var belt_y = (top + bot) * 0.55
			draw_line(Vector2(-waist_w * 0.4, belt_y), Vector2(waist_w * 0.4, belt_y),
					  Color(0.1, 0.1, 0.1), thickness * 0.8)
			draw_circle(Vector2(0, belt_y), 2, Color(0.1, 0.1, 0.1))
			
		"leotard":
			# レオタード
			var suit_poly = PoolVector2Array([
				Vector2(-sw * 0.42, top),
				Vector2(sw * 0.42, top),
				Vector2(waist_w * 0.45, bot),
				Vector2(-waist_w * 0.45, bot),
			])
			draw_colored_polygon(suit_poly, body_color)
			draw_line(suit_poly[0], suit_poly[1], outline, 1.5)
			draw_line(suit_poly[1], suit_poly[2], outline, 1.5)
			draw_line(suit_poly[2], suit_poly[3], outline, 1.5)
			draw_line(suit_poly[3], suit_poly[0], outline, 1.5)
			
		"armor":
			# 鎧
			var armor_poly = PoolVector2Array([
				Vector2(-sw * 0.45, top),
				Vector2(sw * 0.45, top),
				Vector2(waist_w * 0.45, bot),
				Vector2(-waist_w * 0.45, bot),
			])
			draw_colored_polygon(armor_poly, body_color)
			draw_line(armor_poly[0], armor_poly[1], outline, 1.5)
			draw_line(armor_poly[1], armor_poly[2], outline, 1.5)
			draw_line(armor_poly[2], armor_poly[3], outline, 1.5)
			draw_line(armor_poly[3], armor_poly[0], outline, 1.5)
			# 鎧の継ぎ目
			draw_line(Vector2(-sw * 0.15, top + 5), Vector2(-sw * 0.15, bot - 3),
					  Color(0.3, 0.3, 0.3), 1.5)
			draw_line(Vector2(sw * 0.15, top + 5), Vector2(sw * 0.15, bot - 3),
					  Color(0.3, 0.3, 0.3), 1.5)
			
		"ninja":
			# 忍者装束
			var ninja_poly = PoolVector2Array([
				Vector2(-sw * 0.4, top),
				Vector2(sw * 0.4, top),
				Vector2(waist_w * 0.4, bot),
				Vector2(-waist_w * 0.4, bot),
			])
			draw_colored_polygon(ninja_poly, body_color)
			draw_line(ninja_poly[0], ninja_poly[1], outline, 1.5)
			draw_line(ninja_poly[1], ninja_poly[2], outline, 1.5)
			draw_line(ninja_poly[2], ninja_poly[3], outline, 1.5)
			draw_line(ninja_poly[3], ninja_poly[0], outline, 1.5)
			# 帯
			draw_line(Vector2(-waist_w * 0.35, bot - 2), Vector2(waist_w * 0.35, bot - 2),
					  acc_color, thickness * 0.7)
			
		"robe":
			# 長袍
			var robe_poly = PoolVector2Array([
				Vector2(-sw * 0.5, top),
				Vector2(sw * 0.5, top),
				Vector2(waist_w * 0.55, bot + 5),
				Vector2(-waist_w * 0.55, bot + 5),
			])
			draw_colored_polygon(robe_poly, body_color)
			draw_line(robe_poly[0], robe_poly[1], outline, 1.5)
			draw_line(robe_poly[1], robe_poly[2], outline, 1.5)
			draw_line(robe_poly[2], robe_poly[3], outline, 1.5)
			draw_line(robe_poly[3], robe_poly[0], outline, 1.5)
			# Vネック
			draw_line(Vector2(0, top + 2), Vector2(-sw * 0.12, top + 10), outline, 1.5)
			draw_line(Vector2(0, top + 2), Vector2(sw * 0.12, top + 10), outline, 1.5)
			
		"suit":
			# タイトスーツ
			var suit_poly = PoolVector2Array([
				Vector2(-sw * 0.4, top),
				Vector2(sw * 0.4, top),
				Vector2(waist_w * 0.4, bot),
				Vector2(-waist_w * 0.4, bot),
			])
			draw_colored_polygon(suit_poly, body_color)
			draw_line(suit_poly[0], suit_poly[1], outline, 1.5)
			draw_line(suit_poly[1], suit_poly[2], outline, 1.5)
			draw_line(suit_poly[2], suit_poly[3], outline, 1.5)
			draw_line(suit_poly[3], suit_poly[0], outline, 1.5)
			# 中央ライン
			draw_line(Vector2(0, top + 3), Vector2(0, bot - 3), acc_color, 1.5)
			
		"dress":
			# ドレス
			var dress_poly = PoolVector2Array([
				Vector2(-sw * 0.45, top),
				Vector2(sw * 0.45, top),
				Vector2(waist_w * 0.5, bot + 8),
				Vector2(-waist_w * 0.5, bot + 8),
			])
			draw_colored_polygon(dress_poly, body_color)
			draw_line(dress_poly[0], dress_poly[1], outline, 1.5)
			draw_line(dress_poly[1], dress_poly[2], outline, 1.5)
			draw_line(dress_poly[2], dress_poly[3], outline, 1.5)
			draw_line(dress_poly[3], dress_poly[0], outline, 1.5)
			
		"coat":
			# ロングコート
			var coat_poly = PoolVector2Array([
				Vector2(-sw * 0.5, top - 2),
				Vector2(sw * 0.5, top - 2),
				Vector2(waist_w * 0.5, bot + 6),
				Vector2(-waist_w * 0.5, bot + 6),
			])
			draw_colored_polygon(coat_poly, body_color)
			draw_line(coat_poly[0], coat_poly[1], outline, 1.5)
			draw_line(coat_poly[1], coat_poly[2], outline, 1.5)
			draw_line(coat_poly[2], coat_poly[3], outline, 1.5)
			draw_line(coat_poly[3], coat_poly[0], outline, 1.5)
			# 襟
			draw_line(Vector2(0, top - 1), Vector2(-sw * 0.2, top + 5), outline, 2.0)
			draw_line(Vector2(0, top - 1), Vector2(sw * 0.2, top + 5), outline, 2.0)
			
		"pants_only":
			# 裸（肌色のまま） - 何も描画しない
			pass
			
		"jacket":
			# ジャケット
			var jacket_poly = PoolVector2Array([
				Vector2(-sw * 0.44, top),
				Vector2(sw * 0.44, top),
				Vector2(waist_w * 0.44, bot),
				Vector2(-waist_w * 0.44, bot),
			])
			draw_colored_polygon(jacket_poly, body_color)
			draw_line(jacket_poly[0], jacket_poly[1], outline, 1.5)
			draw_line(jacket_poly[1], jacket_poly[2], outline, 1.5)
			draw_line(jacket_poly[2], jacket_poly[3], outline, 1.5)
			draw_line(jacket_poly[3], jacket_poly[0], outline, 1.5)
			# ファスナーライン
			draw_line(Vector2(0, top + 2), Vector2(0, bot - 2), acc_color, 1.5)
			
		"tunic":
			# チュニック
			var tunic_poly = PoolVector2Array([
				Vector2(-sw * 0.48, top),
				Vector2(sw * 0.48, top),
				Vector2(waist_w * 0.5, bot + 4),
				Vector2(-waist_w * 0.5, bot + 4),
			])
			draw_colored_polygon(tunic_poly, body_color)
			draw_line(tunic_poly[0], tunic_poly[1], outline, 1.5)
			draw_line(tunic_poly[1], tunic_poly[2], outline, 1.5)
			draw_line(tunic_poly[2], tunic_poly[3], outline, 1.5)
			draw_line(tunic_poly[3], tunic_poly[0], outline, 1.5)
			
		"bandage":
			# 包帯
			var band_poly = PoolVector2Array([
				Vector2(-sw * 0.38, top),
				Vector2(sw * 0.38, top),
				Vector2(waist_w * 0.38, bot),
				Vector2(-waist_w * 0.38, bot),
			])
			draw_colored_polygon(band_poly, body_color)
			draw_line(band_poly[0], band_poly[1], outline, 1.5)
			draw_line(band_poly[1], band_poly[2], outline, 1.5)
			draw_line(band_poly[2], band_poly[3], outline, 1.5)
			draw_line(band_poly[3], band_poly[0], outline, 1.5)
			# 包帯の横線
			for i in range(3):
				var by = top + (bot - top) * (0.3 + i * 0.2)
				draw_line(Vector2(-sw * 0.3, by), Vector2(sw * 0.3, by),
						  Color(0.6, 0.5, 0.4), 2.0)
			
		"cloak":
			# マント（半透明）
			var cloak_poly = PoolVector2Array([
				Vector2(-sw * 0.55, top - 3),
				Vector2(sw * 0.55, top - 3),
				Vector2(waist_w * 0.6, bot + 8),
				Vector2(-waist_w * 0.6, bot + 8),
			])
			draw_colored_polygon(cloak_poly, Color(body_color.r, body_color.g, body_color.b, 0.6))
			draw_line(cloak_poly[0], cloak_poly[1], outline, 1.5)
			draw_line(cloak_poly[1], cloak_poly[2], outline, 1.5)
			draw_line(cloak_poly[2], cloak_poly[3], outline, 1.5)
			draw_line(cloak_poly[3], cloak_poly[0], outline, 1.5)
			
		"wrestling":
			# プロレス用トランクス
			var trunks_y = bot - 4
			draw_line(Vector2(-waist_w * 0.4, trunks_y), Vector2(waist_w * 0.4, trunks_y),
					  acc_color, thickness)
			# バックル
			draw_rect(Rect2(-3, trunks_y - 2, 6, 5), Color(0.9, 0.7, 0.1))
			draw_rect(Rect2(-3, trunks_y - 2, 6, 5), outline, false, 1.0)
			
		"light":
			# 軽装
			var vest_poly = PoolVector2Array([
				Vector2(-sw * 0.35, top),
				Vector2(sw * 0.35, top),
				Vector2(waist_w * 0.35, bot),
				Vector2(-waist_w * 0.35, bot),
			])
			draw_colored_polygon(vest_poly, body_color)
			draw_line(vest_poly[0], vest_poly[1], outline, 1.5)
			draw_line(vest_poly[1], vest_poly[2], outline, 1.5)
			draw_line(vest_poly[2], vest_poly[3], outline, 1.5)
			draw_line(vest_poly[3], vest_poly[0], outline, 1.5)
			
		"bodysuit":
			# ボディスーツ
			var suit_poly = PoolVector2Array([
				Vector2(-sw * 0.4, top),
				Vector2(sw * 0.4, top),
				Vector2(waist_w * 0.4, bot),
				Vector2(-waist_w * 0.4, bot),
			])
			draw_colored_polygon(suit_poly, body_color)
			draw_line(suit_poly[0], suit_poly[1], outline, 1.5)
			draw_line(suit_poly[1], suit_poly[2], outline, 1.5)
			draw_line(suit_poly[2], suit_poly[3], outline, 1.5)
			draw_line(suit_poly[3], suit_poly[0], outline, 1.5)
			# 鱗模様のヒント
			for i in range(3):
				var sy = top + (bot - top) * (0.25 + i * 0.25)
				draw_arc(Vector2(-8, sy), 4, 0, PI, 4, Color(0, 0, 0, 0.3), 1.0)
				draw_arc(Vector2(8, sy), 4, 0, PI, 4, Color(0, 0, 0, 0.3), 1.0)
				
		"random":
			# カラフル変化（Chaos）
			var chaos_hue = fmod(anim_timer * 0.5, 1.0)
			var chaos_color = Color.from_hsv(chaos_hue, 0.8, 0.8)
			var random_poly = PoolVector2Array([
				Vector2(-sw * 0.4, top),
				Vector2(sw * 0.4, top),
				Vector2(waist_w * 0.4, bot),
				Vector2(-waist_w * 0.4, bot),
			])
			draw_colored_polygon(random_poly, chaos_color)
			draw_line(random_poly[0], random_poly[1], outline, 1.5)
			draw_line(random_poly[1], random_poly[2], outline, 1.5)
			draw_line(random_poly[2], random_poly[3], outline, 1.5)
			draw_line(random_poly[3], random_poly[0], outline, 1.5)
			
		_:
			# デフォルト（肌色のまま）
			pass


# ============================================================
# NEW: 攻撃エフェクト描画
# ============================================================

func _draw_attack_vfx(hand_pos: Vector2, attack_level: int, facing_right: bool,
					   hitstun_type: String = "normal") -> void:
	"""攻撃レベルに応じたヒットエフェクトを描画"""
	var dir = 1 if facing_right else -1
	
	match attack_level:
		0:  # 弱攻撃：小さなスパーク
			draw_circle(hand_pos, 3, Color(1, 1, 1, 0.7))
			draw_line(hand_pos - Vector2(3, 0), hand_pos + Vector2(3, 0),
					  Color(1, 1, 1, 0.4), 1.0)
			
		1:  # 中攻撃：スピード線＋中スパーク
			for i in range(3):
				var offset = Vector2(0, (i - 1) * 4)
				draw_line(hand_pos - Vector2(dir * 10, 0) + offset,
						  hand_pos + offset, Color(1, 1, 1, 0.5), 2.0)
			draw_circle(hand_pos, 5, Color(1, 1, 0.8, 0.7))
			draw_circle(hand_pos, 2, Color(1, 1, 1, 0.9))
			
		2:  # 強攻撃：衝撃波＋大スパーク
			draw_arc(hand_pos, 12, 0, 2 * PI, 12, Color(1, 0.8, 0.2, 0.5), 3.0)
			draw_arc(hand_pos, 6, 0, 2 * PI, 8, Color(1, 1, 1, 0.7), 2.0)
			for i in range(8):
				var angle = i * PI / 4
				draw_line(hand_pos, hand_pos + Vector2(cos(angle), sin(angle)) * 8,
						  Color(1, 1, 1, 0.6), 2.0)
			draw_circle(hand_pos, 7, Color(1, 1, 1, 0.8))
			
		3:  # 必殺技：大きく＋色付き
			draw_arc(hand_pos, 18, 0, 2 * PI, 16, Color(1, 0.6, 0.2, 0.5), 4.0)
			draw_circle(hand_pos, 12, Color(1, 0.9, 0.5, 0.3))
			for i in range(12):
				var angle = i * PI / 6
				draw_line(hand_pos, hand_pos + Vector2(cos(angle), sin(angle)) * 12,
						  Color(1, 0.8, 0.3, 0.7), 2.0)
			draw_circle(hand_pos, 5, Color(1, 1, 1, 0.9))
			
		4:  # スーパーアート：巨大フラッシュ
			draw_circle(hand_pos, 25, Color(1, 1, 1, 0.8))
			draw_circle(hand_pos, 15, Color(1, 0.9, 0.5, 0.6))
			for i in range(16):
				var angle = i * PI / 8
				draw_line(hand_pos, hand_pos + Vector2(cos(angle), sin(angle)) * 20,
						  Color(1, 1, 0.8, 0.5), 3.0)
			draw_arc(hand_pos, 20, 0, 2 * PI, 24, Color(1, 1, 1, 0.4), 2.0)

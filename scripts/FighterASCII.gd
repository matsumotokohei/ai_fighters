extends Node2D

var anim_timer: float = 0.0
var hit_flash_timer: float = 0.0
var hit_flash_intensity: float = 1.0
var body_bob_offset: float = 0.0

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

var _font = null
var _char_size: float = 20.0
var _draw_scale: float = 2.0

const DIR_CHARS = { 0: "-", 1: "\\", 2: "|", 3: "/", 4: "-" }

func _ready() -> void:
	z_index = 10
	_init_font()

func _init_font() -> void:
	var dyn = DynamicFont.new()
	var fd = load("res://fonts/UbuntuMono-Regular.ttf")
	if fd:
		dyn.font_data = fd
	else:
		fd = load("res://fonts/Lato-Medium.ttf")
		if fd:
			dyn.font_data = fd
	dyn.size = int(_char_size)
	_font = dyn

func update_visual(fighter, delta: float) -> void:
	_update_animation(fighter, delta)
	update()

func _update_animation(fighter, delta: float) -> void:
	anim_timer += delta
	if hit_flash_timer > 0:
		hit_flash_timer -= delta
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

func _draw() -> void:
	# ★ テスト描画: 赤い円 ← これが見えれば _draw() 自体は機能している
	draw_circle(Vector2(0, 0), 40, Color(1, 0, 0))
	
	if not get_parent() is KinematicBody2D:
		return
	var fighter = get_parent() as KinematicBody2D
	if not fighter.char_data or fighter.char_data.empty():
		return

	var props = fighter.char_data.get("body_props", {})
	var colors = fighter.char_data.get("colors", {})

	var body_color = colors.get("body", Color(1, 1, 1))
	var head_color = colors.get("head", Color(1.0, 0.8, 0.6))
	var limb_color = colors.get("limb", Color(1, 1, 1))
	var accent_color = colors.get("accent", Color(1, 1, 1))
	var hair_color = colors.get("hair", Color(0, 0, 0))

	_calculate_pose(fighter, props)

	var yo = body_bob_offset

	draw_set_transform(Vector2(0, 0), 0, Vector2(_draw_scale, _draw_scale))

	var hc = Vector2(head_pos.x, head_pos.y + yo)
	_draw_char(hc, "O", head_color)
	_draw_char(Vector2(neck_pos.x, neck_pos.y + yo), "+", body_color)

	var tt = Vector2(torso_top.x, torso_top.y + yo)
	var tb = Vector2(torso_bottom.x, torso_bottom.y + yo)
	_draw_segment(tt, tb, body_color)

	_draw_segment(
		Vector2(shoulder_l.x, shoulder_l.y + yo),
		Vector2(elbow_l.x, elbow_l.y + yo), limb_color)
	_draw_segment(
		Vector2(elbow_l.x, elbow_l.y + yo),
		Vector2(hand_l.x, hand_l.y + yo), limb_color)
	_draw_segment(
		Vector2(shoulder_r.x, shoulder_r.y + yo),
		Vector2(elbow_r.x, elbow_r.y + yo), limb_color)
	_draw_segment(
		Vector2(elbow_r.x, elbow_r.y + yo),
		Vector2(hand_r.x, hand_r.y + yo), limb_color)

	_draw_segment(
		Vector2(hip_l.x, hip_l.y + yo),
		Vector2(knee_l.x, knee_l.y + yo), limb_color)
	_draw_segment(
		Vector2(knee_l.x, knee_l.y + yo),
		Vector2(foot_l.x, foot_l.y + yo), limb_color)
	_draw_segment(
		Vector2(hip_r.x, hip_r.y + yo),
		Vector2(knee_r.x, knee_r.y + yo), limb_color)
	_draw_segment(
		Vector2(knee_r.x, knee_r.y + yo),
		Vector2(foot_r.x, foot_r.y + yo), limb_color)

	var face = fighter.facing_right
	_draw_char(Vector2(hand_l.x, hand_l.y + yo), ")" if face else "(", limb_color)
	_draw_char(Vector2(hand_r.x, hand_r.y + yo), "(" if face else ")", limb_color)

	_draw_char(Vector2(foot_l.x, foot_l.y + yo), "v", limb_color)
	_draw_char(Vector2(foot_r.x, foot_r.y + yo), "v", limb_color)

	_draw_hair(fighter, hc, props, hair_color)
	_draw_accessory(fighter, hc, props, accent_color)

	if hit_flash_timer > 0:
		var fl = hit_flash_intensity * 0.7 * (hit_flash_timer / 0.1)
		var hs = props.get("head_size", 12) * 2
		draw_rect(Rect2(Vector2(-hs, -hs * 2), Vector2(hs * 2, hs * 4)),
			Color(1, 1, 1, fl))

func _draw_char(pos: Vector2, ch: String, color: Color) -> void:
	if _font:
		draw_string(_font, pos - Vector2(_char_size * 0.25, _char_size * 0.5), ch, color)

func _dir_char(dx: float, dy: float) -> String:
	if abs(dx) < 1 and abs(dy) < 1:
		return "."
	var angle = atan2(dy, dx)
	var deg = rad2deg(angle)
	if deg < 0:
		deg += 360
	if deg < 22.5 or deg >= 337.5:
		return "-"
	elif deg < 67.5:
		return "\\"
	elif deg < 112.5:
		return "|"
	elif deg < 157.5:
		return "/"
	elif deg < 202.5:
		return "-"
	elif deg < 247.5:
		return "\\"
	elif deg < 292.5:
		return "|"
	else:
		return "/"

func _draw_segment(from: Vector2, to: Vector2, color: Color) -> void:
	var d = to - from
	var dist = d.length()
	if dist < 2:
		return
	var n = max(1, int(dist / (_char_size * 0.7)))
	var step = d / n
	for i in range(n + 1):
		var p = from + step * i
		var ch = _dir_char(d.x, d.y)
		_draw_char(p, ch, color)

func _calculate_pose(fighter, props: Dictionary) -> void:
	var state = fighter.state
	var hs = props.get("head_size", 12)
	var tl = props.get("torso_len", 30)
	var al = props.get("arm_len", 24)
	var ll = props.get("leg_len", 28)
	var sw = props.get("shoulder_width", 14)

	head_pos = Vector2(0, -tl - hs)
	neck_pos = Vector2(0, -tl)
	torso_top = Vector2(0, -tl)
	torso_bottom = Vector2(0, 0)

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
	var wc = sin(anim_timer * 10.0)
	shoulder_l = Vector2(-sw/2, -tl)
	shoulder_r = Vector2(sw/2, -tl)
	elbow_l = Vector2(-sw/2 - 3 + wc * 3, -tl + al * 0.4)
	elbow_r = Vector2(sw/2 + 3 - wc * 3, -tl + al * 0.4)
	hand_l = Vector2(-sw/2 - 5 + wc * 5, -tl + al * 0.8)
	hand_r = Vector2(sw/2 + 5 - wc * 5, -tl + al * 0.8)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2 - wc * 3, ll * 0.6)
	knee_r = Vector2(sw/3 + 2 + wc * 3, ll * 0.6)
	foot_l = Vector2(-sw/3 - 4 - wc * 4, ll)
	foot_r = Vector2(sw/3 + 4 + wc * 4, ll)

func _crouch_pose(tl, al, ll, sw: float) -> void:
	var co = tl * 0.3
	head_pos.y += co
	torso_top.y += co
	torso_bottom.y += co
	shoulder_l = Vector2(-sw/2, -tl + co)
	shoulder_r = Vector2(sw/2, -tl + co)
	elbow_l = Vector2(-sw/2 - 4, -tl + al * 0.5 + co)
	elbow_r = Vector2(sw/2 + 4, -tl + al * 0.5 + co)
	hand_l = Vector2(-sw/2 - 6, -tl + al * 0.9 + co)
	hand_r = Vector2(sw/2 + 6, -tl + al * 0.9 + co)
	hip_l = Vector2(-sw/3, co)
	hip_r = Vector2(sw/3, co)
	knee_l = Vector2(-sw/3 - 3, ll * 0.4 + co)
	knee_r = Vector2(sw/3 + 3, ll * 0.4 + co)
	foot_l = Vector2(-sw/3 - 5, ll * 0.5 + co)
	foot_r = Vector2(sw/3 + 5, ll * 0.5 + co)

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
	var co = tl * 0.3
	head_pos.y += co
	torso_top.y += co
	torso_bottom.y += co
	shoulder_l = Vector2(-sw/2, -tl + co)
	shoulder_r = Vector2(sw/2, -tl + co)
	elbow_l = Vector2(-sw/2 - 2, -tl + al * 0.5 + co)
	elbow_r = Vector2(sw/2 + 6, -tl + al * 0.3 + co)
	hand_l = Vector2(-sw/2 - 4, -tl + al * 0.7 + co)
	hand_r = Vector2(sw/2 + 3, -tl + al * 0.3 + co)
	hip_l = Vector2(-sw/3, co)
	hip_r = Vector2(sw/3, co)
	knee_l = Vector2(-sw/3 - 3, ll * 0.4 + co)
	knee_r = Vector2(sw/3 + 3, ll * 0.4 + co)
	foot_l = Vector2(-sw/3 - 5, ll * 0.5 + co)
	foot_r = Vector2(sw/3 + 5, ll * 0.5 + co)

func _hitstun_pose(tl, al, ll, sw: float) -> void:
	var sh = sin(anim_timer * 30.0) * 2
	shoulder_l = Vector2(-sw/2 + sh, -tl + 2)
	shoulder_r = Vector2(sw/2 + sh, -tl + 2)
	elbow_l = Vector2(-sw/2 - 5 + sh, -tl + al * 0.4)
	elbow_r = Vector2(sw/2 + 5 + sh, -tl + al * 0.4)
	hand_l = Vector2(-sw/2 - 8 + sh, -tl + al * 0.7)
	hand_r = Vector2(sw/2 + 8 + sh, -tl + al * 0.7)
	hip_l = Vector2(-sw/3 + sh, 0)
	hip_r = Vector2(sw/3 + sh, 0)
	knee_l = Vector2(-sw/3 - 2 + sh, ll * 0.65)
	knee_r = Vector2(sw/3 + 2 + sh, ll * 0.65)
	foot_l = Vector2(-sw/3 - 4 + sh, ll)
	foot_r = Vector2(sw/3 + 4 + sh, ll)

func _crouch_hitstun_pose(tl, al, ll, sw: float) -> void:
	var co = tl * 0.3
	var sh = sin(anim_timer * 30.0) * 2
	head_pos.y += co
	torso_top.y += co
	torso_bottom.y += co
	shoulder_l = Vector2(-sw/2 + sh, -tl + co)
	shoulder_r = Vector2(sw/2 + sh, -tl + co)
	elbow_l = Vector2(-sw/2 - 4 + sh, -tl + al * 0.5 + co)
	elbow_r = Vector2(sw/2 + 4 + sh, -tl + al * 0.5 + co)
	hand_l = Vector2(-sw/2 - 7 + sh, -tl + al * 0.8 + co)
	hand_r = Vector2(sw/2 + 7 + sh, -tl + al * 0.8 + co)
	hip_l = Vector2(-sw/3 + sh, co)
	hip_r = Vector2(sw/3 + sh, co)
	knee_l = Vector2(-sw/3 - 3 + sh, ll * 0.4 + co)
	knee_r = Vector2(sw/3 + 3 + sh, ll * 0.4 + co)
	foot_l = Vector2(-sw/3 - 5 + sh, ll * 0.5 + co)
	foot_r = Vector2(sw/3 + 5 + sh, ll * 0.5 + co)

func _air_hitstun_pose(tl, al, ll, sw: float) -> void:
	var sp = anim_timer * 10.0
	shoulder_l = Vector2(-sw/2 * cos(sp) - 5, -tl + 2)
	shoulder_r = Vector2(sw/2 * cos(sp) + 5, -tl + 2)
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

func _light_attack_pose(fighter, tl, al, ll, sw: float, state) -> void:
	var ext = sin(anim_timer * 30.0) * 5
	var ip = state == fighter.State.ATTACK_LP
	if ip:
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2, -tl)
		elbow_l = Vector2(-sw/2 - 3, -tl + al * 0.4)
		elbow_r = Vector2(sw/2 + 10, -tl + al * 0.2)
		hand_l = Vector2(-sw/2 - 5, -tl + al * 0.8)
		hand_r = Vector2(sw/2 + 8 + ext, -tl + al * 0.2)
	else:
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2, -tl)
		elbow_l = Vector2(-sw/2 - 3, -tl + al * 0.4)
		elbow_r = Vector2(sw/2 + 3, -tl + al * 0.4)
		hand_l = Vector2(-sw/2 - 5, -tl + al * 0.8)
		hand_r = Vector2(sw/2 + 5, -tl + al * 0.8)
		knee_r = Vector2(sw/3 + 5, ll * 0.2)
		foot_r = Vector2(sw/3 + 8, ll * 0.1)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.6)
	foot_l = Vector2(-sw/3 - 4, ll)

func _medium_attack_pose(fighter, tl, al, ll, sw: float, state) -> void:
	var ip = state == fighter.State.ATTACK_MP
	if ip:
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2, -tl)
		elbow_l = Vector2(-sw/2 - 3, -tl + al * 0.4)
		elbow_r = Vector2(sw/2 + 15, -tl + al * 0.1)
		hand_l = Vector2(-sw/2 - 5, -tl + al * 0.8)
		hand_r = Vector2(sw/2 + 18, -tl + al * 0.1)
	else:
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2, -tl)
		elbow_l = Vector2(-sw/2 - 5, -tl + al * 0.3)
		elbow_r = Vector2(sw/2 + 3, -tl + al * 0.4)
		hand_l = Vector2(-sw/2 - 8, -tl + al * 0.6)
		hand_r = Vector2(sw/2 + 5, -tl + al * 0.8)
		knee_r = Vector2(sw/3 + 3, -ll * 0.1)
		foot_r = Vector2(sw/3 + 8, -ll * 0.2)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.6)
	foot_l = Vector2(-sw/3 - 4, ll)

func _heavy_attack_pose(fighter, tl, al, ll, sw: float, state) -> void:
	var ip = state == fighter.State.ATTACK_HP
	if ip:
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2, -tl)
		elbow_l = Vector2(-sw/2 - 3, -tl + al * 0.4)
		elbow_r = Vector2(sw/2 - 2, -tl + al * 0.2)
		hand_l = Vector2(-sw/2 - 5, -tl + al * 0.8)
		hand_r = Vector2(sw/2 + 5, -tl + al * 0.3)
	else:
		shoulder_l = Vector2(-sw/2, -tl)
		shoulder_r = Vector2(sw/2, -tl)
		elbow_l = Vector2(-sw/2 - 5, -tl + al * 0.3)
		elbow_r = Vector2(sw/2 + 3, -tl + al * 0.4)
		hand_l = Vector2(-sw/2 - 8, -tl + al * 0.6)
		hand_r = Vector2(sw/2 + 5, -tl + al * 0.8)
		knee_r = Vector2(sw/3 + 10, 0)
		foot_r = Vector2(sw/3 + 15, -ll * 0.1)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.6)
	foot_l = Vector2(-sw/3 - 4, ll)

func _throw_pose(tl, al, ll, sw: float) -> void:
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
	var cp = anim_timer < 0.2
	if cp:
		shoulder_l = Vector2(-sw/2 - 3, -tl)
		shoulder_r = Vector2(sw/2 + 3, -tl)
		elbow_l = Vector2(-sw/2 - 8, -tl + al * 0.5)
		elbow_r = Vector2(sw/2 + 10, -tl + al * 0.5)
		hand_l = Vector2(-sw/2 - 5, -tl + al * 0.9)
		hand_r = Vector2(sw/2 + 8, -tl + al * 0.9)
		var cr = tl * 0.15
		head_pos.y += cr
		torso_top.y += cr
		torso_bottom.y += cr
	else:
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
	var pw = min(1.0, anim_timer * 5.0)
	shoulder_l = Vector2(-sw/2 - 3 * pw, -tl + 2 * pw)
	shoulder_r = Vector2(sw/2 + 3 * pw, -tl + 2 * pw)
	elbow_l = Vector2(-sw/2 - 5 * pw, -tl + al * 0.3)
	elbow_r = Vector2(sw/2 + 5 * pw, -tl + al * 0.3)
	hand_l = Vector2(-sw/2 - 5, -tl + al * 0.6)
	hand_r = Vector2(sw/2 + 10, -tl + al * 0.1)
	hip_l = Vector2(-sw/3, 0)
	hip_r = Vector2(sw/3, 0)
	knee_l = Vector2(-sw/3 - 2, ll * 0.55)
	knee_r = Vector2(sw/3 + 2, ll * 0.55)
	foot_l = Vector2(-sw/3 - 4, ll)
	foot_r = Vector2(sw/3 + 4, ll)

func _draw_hair(fighter, hp: Vector2, props: Dictionary, hair_color: Color) -> void:
	if not fighter.char_data:
		return
	var name = fighter.char_data.get("name", "")
	var hs = props.get("head_size", 12)

	match name:
		"Kenjin":
			_draw_char(hp + Vector2(0, -hs * 0.7), "^", hair_color)
		"Mizuki":
			_draw_char(hp + Vector2(-hs * 0.5, -hs * 0.4), "<", hair_color)
			_draw_char(hp + Vector2(hs * 0.5, -hs * 0.4), ">", hair_color)
		"Gorilla":
			_draw_char(hp + Vector2(0, -hs * 0.5), "|", hair_color)
			_draw_char(hp + Vector2(0, -hs * 0.8), "|", hair_color)
		"Shadow":
			_draw_char(hp + Vector2(0, hs * 0.3), ">", hair_color)
		"Blaze":
			var fl = sin(anim_timer * 10.0) * 2
			_draw_char(hp + Vector2(0, -hs * 0.6 + fl), "*", Color(1, 0.5, 0))
			_draw_char(hp + Vector2(-hs * 0.4, -hs * 0.4 + fl), "*", Color(1, 0.3, 0))
			_draw_char(hp + Vector2(hs * 0.4, -hs * 0.4 + fl), "*", Color(1, 0.3, 0))
		"Crystal":
			_draw_char(hp + Vector2(0, -hs * 0.5), "^", Color(0.6, 0.9, 1.0))
		"Titan":
			pass
		"Thunder":
			_draw_char(hp + Vector2(0, -hs * 0.6), "~", Color(1, 1, 0))
			_draw_char(hp + Vector2(-hs * 0.3, -hs * 0.5), "~", Color(1, 1, 0))
			_draw_char(hp + Vector2(hs * 0.3, -hs * 0.5), "~", Color(1, 1, 0))
		"Wind":
			_draw_char(hp + Vector2(0, -hs * 0.6), "~", Color(0.8, 0.9, 1))
		"Bone":
			_draw_char(hp + Vector2(0, -hs * 0.5), "^", Color(0.9, 0.85, 0.7))
		"Psycho":
			_draw_char(hp + Vector2(0, -hs * 0.6), "@", Color(0.8, 0.2, 0.8))
		"Metal":
			_draw_char(hp + Vector2(0, -hs * 0.5), "#", Color(0.6, 0.6, 0.6))
		"Flame":
			_draw_char(hp + Vector2(0, -hs * 0.6), "*", Color(1, 0.4, 0))
			_draw_char(hp + Vector2(-hs * 0.3, -hs * 0.5), "*", Color(1, 0.6, 0))
			_draw_char(hp + Vector2(hs * 0.3, -hs * 0.5), "*", Color(1, 0.4, 0))
		"Frost":
			_draw_char(hp + Vector2(0, -hs * 0.6), "*", Color(0.5, 0.8, 1))
		"Storm":
			_draw_char(hp + Vector2(0, -hs * 0.5), "~", Color(0.3, 0.5, 0.8))
			_draw_char(hp + Vector2(hs * 0.4, -hs * 0.5), "~", Color(0.3, 0.5, 0.8))
		"Nova":
			_draw_char(hp + Vector2(0, -hs * 0.6), "@", Color(1, 0.9, 0.3))
		"Earth":
			_draw_char(hp + Vector2(0, -hs * 0.5), "#", Color(0.5, 0.35, 0.2))
		"Spirit":
			_draw_char(hp + Vector2(0, -hs * 0.6), "@", Color(0.7, 0.5, 1.0, 0.6))
		"Chaos":
			_draw_char(hp + Vector2(-hs * 0.3, -hs * 0.4), "?", Color(1, 0, 1))
			_draw_char(hp + Vector2(hs * 0.3, -hs * 0.4), "?", Color(0, 1, 1))
		_:
			_draw_char(hp + Vector2(0, -hs * 0.5), "^", hair_color)

func _draw_accessory(fighter, hp: Vector2, props: Dictionary, accent_color: Color) -> void:
	if not fighter.char_data:
		return
	var name = fighter.char_data.get("name", "")
	var hs = props.get("head_size", 12)

	match name:
		"Kenjin":
			_draw_char(hp + Vector2(0, -hs * 0.2), "=", accent_color)
		"Mizuki":
			_draw_char(hp + Vector2(-hs * 0.7, -hs * 0.3), "@", accent_color)
			_draw_char(hp + Vector2(hs * 0.7, -hs * 0.3), "@", accent_color)
		"Gorilla":
			_draw_char(hp + Vector2(0, -hs * 0.1), "=", Color(0.8, 0.4, 0))
		"Shadow":
			_draw_char(hp + Vector2(0, -hs * 0.5), "*", Color(0.8, 0, 0))
		"Blaze":
			pass
		"Titan":
			_draw_char(hp + Vector2(-hs * 0.3, -hs * 0.7), "<", accent_color)
			_draw_char(hp + Vector2(hs * 0.3, -hs * 0.7), ">", accent_color)
		"Thunder":
			_draw_char(hp + Vector2(0, -hs * 0.6), "~", accent_color)
		"Metal":
			_draw_char(hp + Vector2(0, -hs * 0.7), "#", accent_color)
		"Nova":
			pass
		"Viper":
			_draw_char(hp + Vector2(0, -hs * 0.1), "*", Color(0.9, 0.9, 0))
		"Crystal":
			_draw_char(hp + Vector2(0, -hs * 0.8), "+", Color(0.5, 0.8, 1.0))
		"Wind":
			_draw_char(hp + Vector2(hs * 0.5, -hs * 0.3), "~", accent_color)
		"Frost":
			_draw_char(hp + Vector2(0, -hs * 0.7), "^", Color(0.6, 0.9, 1.0))
		"Storm":
			_draw_char(hp + Vector2(0, -hs * 0.8), "O", Color(0.5, 0.6, 0.7))
		"Earth":
			pass
		"Bone":
			_draw_char(hp + Vector2(0, -hs * 0.7), "Y", Color(0.9, 0.85, 0.7))
		"Psycho":
			_draw_char(hp + Vector2(0, -hs * 0.1), "O", Color(0.8, 0.2, 0.8))
		"Flame":
			_draw_char(hp + Vector2(-hs * 0.4, -hs * 0.6), "*", Color(1.0, 0.4, 0.0))
			_draw_char(hp + Vector2(hs * 0.4, -hs * 0.6), "*", Color(1.0, 0.4, 0.0))
		"Chaos":
			_draw_char(hp + Vector2(0, -hs * 0.6), "?", Color(1, 0, 1))

func hit_flash(intensity: float = 1.0) -> void:
	hit_flash_timer = 0.1
	hit_flash_intensity = intensity

extends Control
# ============================================================
# DebugOverlay.gd — デバッグ情報表示オーバーレイ
# F2キーで表示/非表示切替
# ============================================================

var p1_fighter = null
var p2_fighter = null
var battle_manager = null

onready var info_label: Label = $InfoLabel

func _ready() -> void:
	visible = false

func _process(delta: float) -> void:
	if not Global.debug_overlay_visible:
		visible = false
		return
	
	visible = true
	_update_debug_info()

func connect_fighters(bm) -> void:
	battle_manager = bm
	if battle_manager:
		p1_fighter = battle_manager.p1_fighter
		p2_fighter = battle_manager.p2_fighter

func _update_debug_info() -> void:
	if not p1_fighter or not p2_fighter:
		info_label.text = "Waiting for fighters..."
		return
	
	var text = ""
	
	# P1情報
	text += "=== P1 (" + _get_char_name(0) + ") ===\n"
	text += _get_fighter_info(p1_fighter)
	text += "\n"
	
	# P2情報
	text += "=== P2 (" + _get_char_name(1) + ") ===\n"
	text += _get_fighter_info(p2_fighter)
	text += "\n"
	
	# ラウンド情報
	if battle_manager:
		text += "Round: " + str(Global.current_round)
		text += " | Timer: " + str(int(battle_manager.round_timer))
		text += "\nScore: " + str(Global.p1_rounds_won) + " - " + str(Global.p2_rounds_won)
	
	info_label.text = text

func _get_char_name(player_idx: int) -> String:
	var idx = Global.player1_char_index if player_idx == 0 else Global.player2_char_index
	return CharacterData.get_character_name(idx)

func _get_fighter_info(f) -> String:
	var state_name = _get_state_name(f.state)
	var facing = "R" if f.facing_right else "L"
	var grounded = "G" if f.is_grounded else "A"
	
	var text = ""
	text += "State: " + state_name + "\n"
	text += "HP: " + str(int(f.health)) + "/" + str(int(f.max_health)) + "\n"
	text += "Meter: " + str(int(f.meter)) + "/" + str(int(f.max_meter)) + "\n"
	text += "Drive: " + str(int(f.drive)) + "/" + str(int(f.max_drive)) + "\n"
	text += "Pos: " + str(int(f.global_position.x)) + "," + str(int(f.global_position.y)) + "\n"
	text += "Facing: " + facing + " | " + grounded + "\n"
	text += "Vel: " + str(int(f.velocity.x)) + "," + str(int(f.velocity.y)) + "\n"
	if f.has_method("get_current_attack"):
		var atk = f.get_current_attack()
		if not atk.empty():
			text += "Atk: " + atk.get("type", "?") + " dmg=" + str(atk.get("damage", 0)) + "\n"
	text += "Cpu: " + ("YES" if f.is_cpu else "NO")
	return text

func _get_state_name(state: int) -> String:
	var names = {
		0: "IDLE", 1: "WALK_F", 2: "WALK_B",
		3: "CROUCH", 4: "CROUCH_W",
		5: "JUMP_U", 6: "JUMP_F", 7: "JUMP_B",
		8: "BLOCK_S", 9: "BLOCK_C", 10: "BLOCK_A",
		11: "HIT_S", 12: "HIT_C", 13: "HIT_A",
		14: "KNDOWN", 15: "GETUP",
		16: "ATK_LP", 17: "ATK_MP", 18: "ATK_HP",
		19: "ATK_LK", 20: "ATK_MK", 21: "ATK_HK",
		22: "THROW",
		23: "SP1", 24: "SP2", 25: "SP3",
		26: "SUPER",
		27: "DI", 28: "DP", 29: "DR", 30: "DRV_REV",
		31: "VICTORY", 32: "DEFEATED"
	}
	return names.get(state, "UNKN(" + str(state) + ")")

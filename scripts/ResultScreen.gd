extends Control
# ============================================================
# ResultScreen.gd — リザルト画面（詳細統計付き）
# ============================================================

var stats_label: Label = null
onready var winner_label: Label = $WinnerLabel
onready var score_label: Label = $ScoreLabel
onready var rematch_btn: Button = $VBoxContainer/RematchBtn
onready var menu_btn: Button = $VBoxContainer/MenuBtn

func _ready() -> void:
	# StatsLabelが存在しなければ動的生成
	if has_node("StatsLabel"):
		stats_label = $StatsLabel
	else:
		stats_label = Label.new()
		stats_label.name = "StatsLabel"
		stats_label.rect_position = Vector2(20, 200)
		stats_label.rect_size = Vector2(600, 100)
		stats_label.set_custom_minimum_size(Vector2(600, 100))
		add_child(stats_label)
	
	_show_results()
	
	# リザルトBGM再生
	SoundManager.play_bgm("result")
	
	rematch_btn.connect("pressed", self, "_on_rematch")
	menu_btn.connect("pressed", self, "_on_back_to_menu")

func _show_results() -> void:
	var winner = Global.get_match_winner()
	if winner == 0:
		winner_label.text = "P1 WIN! (" + CharacterData.get_character_name(Global.player1_char_index) + ")"
		winner_label.modulate = Color(0.2, 1.0, 0.2)
	elif winner == 1:
		winner_label.text = "P2 WIN! (" + CharacterData.get_character_name(Global.player2_char_index) + ")"
		winner_label.modulate = Color(1.0, 0.2, 0.2)
	else:
		winner_label.text = "DRAW!"
		winner_label.modulate = Color(1.0, 1.0, 0.0)
	
	score_label.text = str(Global.p1_rounds_won) + " - " + str(Global.p2_rounds_won)
	
	# 詳細統計表示
	_build_stats_text()

func _build_stats_text() -> void:
	if not stats_label:
		return
	var p1_name = CharacterData.get_character_name(Global.player1_char_index)
	var p2_name = CharacterData.get_character_name(Global.player2_char_index)
	var s1 = Global.match_stats.get("p1", {})
	var s2 = Global.match_stats.get("p2", {})
	
	var text = ""
	text += p1_name + " (P1) — Max Combo: " + str(s1.get("max_combo", 0))
	text += " | Total Damage: " + str(s1.get("total_damage", 0))
	if s1.get("finish_move", "") != "":
		text += " | Finisher: " + s1["finish_move"]
	text += "\n"
	text += p2_name + " (P2) — Max Combo: " + str(s2.get("max_combo", 0))
	text += " | Total Damage: " + str(s2.get("total_damage", 0))
	if s2.get("finish_move", "") != "":
		text += " | Finisher: " + s2["finish_move"]
	
	stats_label.text = text

func _on_rematch() -> void:
	SoundManager.play_se("cursor_ok")
	SoundManager.stop_bgm()
	Global.reset_match()
	SceneManager.goto_scene("res://scenes/CharacterSelect.tscn")

func _on_back_to_menu() -> void:
	SoundManager.play_se("cursor_cancel")
	SoundManager.stop_bgm()
	Global.reset_match()
	SceneManager.goto_scene("res://scenes/MainMenu.tscn")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("menu_accept"):
		SoundManager.play_se("cursor_ok")
		_on_rematch()
	if event.is_action_pressed("menu_back"):
		SoundManager.play_se("cursor_cancel")
		_on_back_to_menu()

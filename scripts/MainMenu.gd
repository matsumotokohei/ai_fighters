extends Control
# ============================================================
# MainMenu.gd — タイトル画面
# ============================================================

onready var title_label: Label = $TitleLabel
onready var vs_player_btn: Button = $VBoxContainer/VsPlayerBtn
onready var vs_cpu_btn: Button = $VBoxContainer/VsCpuBtn
var training_btn: Button = null
onready var options_btn: Button = $VBoxContainer/OptionsBtn

func _ready() -> void:
	vs_player_btn.connect("pressed", self, "_on_vs_player")
	vs_cpu_btn.connect("pressed", self, "_on_vs_cpu")
	
	# トレーニングボタンを動的に追加（シーンにない場合でも動作）
	if $VBoxContainer.has_node("TrainingBtn"):
		training_btn = $VBoxContainer/TrainingBtn
	else:
		training_btn = Button.new()
		training_btn.text = "TRAINING"
		training_btn.rect_min_size = vs_player_btn.rect_min_size
		$VBoxContainer.add_child(training_btn)
		$VBoxContainer.move_child(training_btn, vs_cpu_btn.get_index() + 1)
	training_btn.connect("pressed", self, "_on_training")
	
	options_btn.connect("pressed", self, "_on_options")
	
	# メニューBGM再生
	SoundManager.play_bgm("menu")
	
	# 自動スクリーンショット（起動確認用）
	Global.auto_screenshot("01_mainmenu", 0.5)
	
	# デバッグモード時のみ自動テスト開始
	if Global.debug_mode:
		Global.run_debug_test()

func _on_vs_player() -> void:
	SoundManager.play_se("cursor_ok")
	Global.game_mode = Global.GameMode.VS_PLAYER
	SceneManager.goto_scene("res://scenes/CharacterSelect.tscn")

func _on_vs_cpu() -> void:
	SoundManager.play_se("cursor_ok")
	Global.game_mode = Global.GameMode.VS_CPU
	Global.training_mode = false
	SceneManager.goto_scene("res://scenes/CharacterSelect.tscn")

func _on_training() -> void:
	SoundManager.play_se("cursor_ok")
	Global.game_mode = Global.GameMode.VS_CPU
	Global.training_mode = true
	# トレーニングモード: デフォルトキャラ（リュウ vs リュウ）で直接バトルへ
	Global.player1_char_index = 0
	Global.player2_char_index = 0
	get_tree().change_scene("res://scenes/BattleScene.tscn")

func _on_options() -> void:
	# オプション画面 (後日実装)
	SoundManager.play_se("cursor_ok")
	pass

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("menu_accept"):
		SoundManager.play_se("cursor_ok")
		SceneManager.goto_scene("res://scenes/CharacterSelect.tscn")

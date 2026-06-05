# SoundManager.gd - オートロードシングルトン
# BGM・効果音の一元管理を行う
# 使用方法: SoundManager.play_se("hit_light"), SoundManager.play_bgm("battle")

extends Node

# --- 公開設定 ---
var bgm_volume: float = 0.8 setget set_bgm_volume
var se_volume: float = 0.7 setget set_se_volume
var master_volume: float = 1.0 setget set_master_volume

# --- 内部変数 ---
var _bgm_player: AudioStreamPlayer = null
var _se_players: Array = []  # 複数同時再生用プール
var _se_paths: Dictionary = {}  # 名前→リソースパス
var _bgm_paths: Dictionary = {}  # 名前→リソースパス
var _current_bgm: String = ""
var _bgm_player2: AudioStreamPlayer = null  # 2nd player for crossfade
var _bgm_final_round: bool = false          # 最終ラウンドBGMフラグ
var _bgm_tempo_up: bool = false             # テンポアップフラグ
var _bgm_in_crossfade: bool = false         # クロスフェード中
var _cached_se: Dictionary = {}  # キャッシュ済み音声リソース
var _cached_bgm: Dictionary = {}
var _max_se_players: int = 8

# BGM動的変化の定数
const TEMPO_UP_PITCH: float = 1.15          # テンポアップ時のピッチ倍率
const CROSSFADE_DURATION: float = 1.5        # クロスフェード時間(秒)
const PITCH_TWEEN_DURATION: float = 2.0      # ピッチ遷移時間(秒)

# サウンド定義（パス）
const SE_PATHS := {
	"cursor_move":   "res://audio/se/cursor_move.ogg",
	"cursor_ok":     "res://audio/se/cursor_ok.ogg",
	"cursor_cancel": "res://audio/se/cursor_cancel.ogg",
	"hit_light":     "res://audio/se/hit_light.ogg",
	"hit_medium":    "res://audio/se/hit_medium.ogg",
	"hit_heavy":     "res://audio/se/hit_heavy.ogg",
	"hit_special":   "res://audio/se/hit_special.ogg",
	"block":         "res://audio/se/block.ogg",
	"ko":            "res://audio/se/ko.ogg",
	"jump":          "res://audio/se/jump.ogg",
	"round_start":   "res://audio/se/round_start.ogg",
	"round_end":     "res://audio/se/round_end.ogg",
	"drive_impact":  "res://audio/se/drive_impact.ogg",
	"drive_parry":   "res://audio/se/drive_parry.ogg",
	"drive_rush":    "res://audio/se/drive_rush.ogg",
	"super_flash":   "res://audio/se/super_flash.ogg",
	"footsteps":     "res://audio/se/footsteps.ogg",
}

const BGM_PATHS := {
	"menu":         "res://audio/bgm/menu.ogg",
	"charselect":   "res://audio/bgm/charselect.ogg",
	"battle":       "res://audio/bgm/battle.ogg",
	"battle_final": "res://audio/bgm/battle_final.ogg",
	"result":       "res://audio/bgm/result.ogg",
}

func _ready():
	# オーディオバスをセットアップ
	_setup_audio_buses()
	
	# BGMプレイヤー作成（メイン）
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "BGMPlayer"
	_bgm_player.bus = "BGM"
	add_child(_bgm_player)
	
	# BGMプレイヤー2（クロスフェード用）
	_bgm_player2 = AudioStreamPlayer.new()
	_bgm_player2.name = "BGMPlayer2"
	_bgm_player2.bus = "BGM"
	_bgm_player2.volume_db = -80.0
	add_child(_bgm_player2)
	
	# SEプレイヤープール作成
	for i in range(_max_se_players):
		var p = AudioStreamPlayer.new()
		p.name = "SEPlayer_%d" % i
		p.bus = "SE"
		add_child(p)
		_se_players.append(p)
	
	# プリロード（SEはメモリにキャッシュ）
	_precache_all()
	
	print("[SoundManager] Initialized. %d SE sounds, %d BGM tracks registered." % [SE_PATHS.size(), BGM_PATHS.size()])
	
func _setup_audio_buses():
	# オーディオバスを分離: Master / BGM / SE / VOICE
	var bus_names = ["Master", "BGM", "SE", "VOICE"]
	for i in range(AudioServer.get_bus_count()):
		var name = AudioServer.get_bus_name(i)
		if not (name in bus_names):
			# 未使用バスを削除
			pass
	# "BGM" バスがなければ追加
	var bgm_idx = AudioServer.get_bus_index("BGM")
	if bgm_idx < 0:
		bgm_idx = AudioServer.get_bus_count()
		AudioServer.add_bus(bgm_idx)
		AudioServer.set_bus_name(bgm_idx, "BGM")
		# BGMバスをデフォルトのMasterの子に
		var master_idx = AudioServer.get_bus_index("Master")
		if master_idx >= 0:
			AudioServer.set_bus_send(bgm_idx, "Master")
	# "SE" バスがなければ追加
	var se_idx = AudioServer.get_bus_index("SE")
	if se_idx < 0:
		se_idx = AudioServer.get_bus_count()
		AudioServer.add_bus(se_idx)
		AudioServer.set_bus_name(se_idx, "SE")
		var master_idx = AudioServer.get_bus_index("Master")
		if master_idx >= 0:
			AudioServer.set_bus_send(se_idx, "Master")
	# "VOICE" バスがなければ追加
	var voice_idx = AudioServer.get_bus_index("VOICE")
	if voice_idx < 0:
		voice_idx = AudioServer.get_bus_count()
		AudioServer.add_bus(voice_idx)
		AudioServer.set_bus_name(voice_idx, "VOICE")
		var master_idx = AudioServer.get_bus_index("Master")
		if master_idx >= 0:
			AudioServer.set_bus_send(voice_idx, "Master")

func _precache_all():
	"""すべてのSEをメモリにプリロード（失敗時はプログラム生成音でフォールバック）"""
	for name in SE_PATHS:
		var path = SE_PATHS[name]
		var res = load(path)
		if res:
			_cached_se[name] = res
		else:
			# WAV読み込み失敗時はプログラム生成音でフォールバック
			print("[SoundManager] WARNING: Could not load SE: %s (%s) — using synth fallback" % [name, path])
			var synth = _generate_se_synth(name)
			if synth:
				_cached_se[name] = synth

func _generate_se_synth(name: String) -> AudioStreamSample:
	"""WAVファイルがない場合のプログラム生成音"""
	match name:
		"hit_light":
			return _generate_tone(800, 0.1, 0.5)
		"hit_medium":
			return _generate_tone(500, 0.15, 0.6)
		"hit_heavy":
			return _generate_tone(300, 0.25, 0.8)
		"hit_special":
			return _generate_tone(200, 0.3, 0.9)
		"block":
			return _generate_tone(1000, 0.08, 0.4)
		"ko":
			return _generate_ko_fanfare()
		"jump":
			return _generate_tone(600, 0.1, 0.3, true)
		"cursor_move":
			return _generate_tone(1200, 0.05, 0.3)
		"cursor_ok":
			return _generate_tone(800, 0.1, 0.5)
		"cursor_cancel":
			return _generate_tone(400, 0.15, 0.5)
		"drive_impact":
			return _generate_tone(100, 0.3, 0.9)
		"drive_parry":
			return _generate_tone(600, 0.2, 0.6)
		"drive_rush":
			return _generate_tone(700, 0.15, 0.5, true)
		"super_flash":
			return _generate_tone(2000, 0.1, 0.8)
		"round_start":
			return _generate_tone(500, 0.5, 0.7)
		"round_end":
			return _generate_tone(400, 0.4, 0.6)
		"footsteps":
			return _generate_tone(300, 0.05, 0.2)
		_:
			return _generate_tone(440, 0.1, 0.5)

func _generate_tone(freq: float, duration: float, volume: float, sweep: bool = false) -> AudioStreamSample:
	"""サイン波のトーンを生成（PCM16-bit, 22050Hz, モノラル）"""
	var sample_rate = 22050
	var num_samples = int(sample_rate * duration)
	if num_samples <= 0:
		num_samples = 1
	
	var data = PoolByteArray()
	data.resize(num_samples * 2)  # 16-bit = 2 bytes per sample
	
	for i in range(num_samples):
		var t = float(i) / sample_rate
		var freq_mod = freq
		if sweep:
			# スイープ（周波数が変化）
			freq_mod = freq * (1.0 + t * 2.0)
		var sample = sin(2.0 * PI * freq_mod * t)
		# エンベロープ（アタック＆ディケイ）
		var env = 1.0
		var attack = 0.01
		var decay = duration * 0.7
		if t < attack:
			env = t / attack
		elif t > decay:
			env = max(0.0, 1.0 - (t - decay) / (duration - decay))
		sample *= env * volume * 0.8
		# 16-bit PCM
		var val = int(sample * 32767)
		val = clamp(val, -32768, 32767)
		var low_byte = val & 0xFF
		var high_byte = (val >> 8) & 0xFF
		data[i * 2] = low_byte
		data[i * 2 + 1] = high_byte
	
	var stream = AudioStreamSample.new()
	stream.format = AudioStreamSample.FORMAT_16_BITS
	stream.stereo = false
	stream.mix_rate = sample_rate
	stream.data = data
	return stream

func _generate_ko_fanfare() -> AudioStreamSample:
	"""KO時のファンファーレ音（2音）"""
	var sample_rate = 22050
	var duration = 0.6
	var num_samples = int(sample_rate * duration)
	if num_samples <= 0:
		num_samples = 1
	
	var data = PoolByteArray()
	data.resize(num_samples * 2)
	
	for i in range(num_samples):
		var t = float(i) / sample_rate
		# 2音: 0〜0.3s = 440Hz, 0.3〜0.6s = 880Hz
		var freq = 440.0 if t < 0.3 else 880.0
		# 移行部分を滑らかに
		if t >= 0.28 and t < 0.32:
			var crossfade = (t - 0.28) / 0.04
			freq = 440.0 * (1.0 - crossfade) + 880.0 * crossfade
		var sample = sin(2.0 * PI * freq * t)
		# エンベロープ
		var env = 1.0
		if t < 0.01:
			env = t / 0.01
		elif t > duration * 0.7:
			env = max(0.0, 1.0 - (t - duration * 0.7) / (duration * 0.3))
		sample *= env * 0.8
		# 倍音を加えてファンファーレらしく
		sample += sin(2.0 * PI * freq * 2.0 * t) * 0.3
		sample += sin(2.0 * PI * freq * 3.0 * t) * 0.15
		
		var val = int(sample * 32767)
		val = clamp(val, -32768, 32767)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	
	var stream = AudioStreamSample.new()
	stream.format = AudioStreamSample.FORMAT_16_BITS
	stream.stereo = false
	stream.mix_rate = sample_rate
	stream.data = data
	return stream

# ---- 効果音再生 ----

func play_se(name: String, volume_scale: float = 1.0, pitch_scale: float = 1.0):
	"""効果音を再生する。未登録の名前は無視"""
	if not _cached_se.has(name):
		print("[SoundManager] WARNING: Unknown SE: %s" % name)
		return
	
	# 空きプレイヤーを探す
	var player = _get_idle_se_player()
	if not player:
		# 全プレイヤー使用中 → 最も古いものを強制停止
		player = _se_players[0]
		player.stop()
	
	player.stream = _cached_se[name]
	player.volume_db = _se_volume_to_db(se_volume * volume_scale)
	player.pitch_scale = pitch_scale
	player.play()

func play_se_at_position(name: String, position: Vector2, volume_scale: float = 1.0, pitch_scale: float = 1.0):
	"""3D空間上の位置から効果音を再生（2D距離減衰簡易版）"""
	# Godot 3.6 2Dでは AudioStreamPlayer2D を使用
	# 簡易実装: 位置による音量減衰は省略（必要なら後で追加）
	play_se(name, volume_scale, pitch_scale)

func stop_all_se():
	"""全SE停止"""
	for p in _se_players:
		if p.playing:
			p.stop()

# ---- BGM再生 ----

func play_bgm(name: String, fade_in: float = 0.0):
	"""BGMを再生する"""
	if not BGM_PATHS.has(name):
		print("[SoundManager] WARNING: Unknown BGM: %s" % name)
		return
	
	if name == _current_bgm and _bgm_player.playing:
		return  # 既に同じBGMが再生中
	
	var path = BGM_PATHS[name]
	var res = load(path)
	if not res:
		print("[SoundManager] WARNING: Could not load BGM: %s (%s)" % [name, path])
		return
	
	# フェードアウト
	if fade_in > 0 and _bgm_player.playing:
		_fade_out_bgm(fade_in * 0.5)
	
	# 動的BGM状態リセット
	_bgm_final_round = false
	_bgm_tempo_up = false
	_bgm_in_crossfade = false
	_bgm_player2.stop()
	
	_bgm_player.stream = res
	_bgm_player.volume_db = _bgm_volume_to_db(bgm_volume)
	_bgm_player.pitch_scale = 1.0
	_bgm_player.play()
	
	if fade_in > 0:
		_bgm_player.volume_db = -80
		var tween = _create_tween()
		tween.tween_property(_bgm_player, "volume_db", _bgm_volume_to_db(bgm_volume), fade_in)
	
	_current_bgm = name
	print("[SoundManager] Playing BGM: %s" % name)

func stop_bgm(fade_out: float = 0.0):
	"""BGMを停止する（両プレイヤー対応）"""
	if fade_out > 0 and (_bgm_player.playing or _bgm_player2.playing):
		_fade_out_bgm(fade_out)
	else:
		_bgm_player.stop()
		_bgm_player2.stop()
	_current_bgm = ""
	_bgm_final_round = false
	_bgm_tempo_up = false
	_bgm_in_crossfade = false

func _fade_out_bgm(duration: float):
	"""BGMフェードアウト（両プレイヤー）"""
	var tween = _create_tween()
	if _bgm_player.playing:
		tween.parallel().tween_property(_bgm_player, "volume_db", -80, duration)
	if _bgm_player2.playing:
		tween.parallel().tween_property(_bgm_player2, "volume_db", -80, duration)
	tween.tween_callback(self, "_stop_all_bgm")

func _stop_all_bgm():
	_bgm_player.stop()
	_bgm_player2.stop()
	_current_bgm = ""
	_bgm_final_round = false
	_bgm_tempo_up = false
	_bgm_in_crossfade = false

# ---- 動的BGM制御（バトル用） ----

func set_bgm_final_round(enabled: bool):
	"""最終ラウンド用BGMに切り替え/解除（クロスフェード）"""
	if enabled == _bgm_final_round:
		return
	_bgm_final_round = enabled
	_apply_bgm_state()

func set_bgm_tempo_up(enabled: bool):
	"""残り10秒時のテンポアップON/OFF（ピッチシフト）"""
	if enabled == _bgm_tempo_up:
		return
	_bgm_tempo_up = enabled
	_apply_bgm_state()

func _apply_bgm_state():
	"""現在の BGM 状態を反映（クロスフェード + ピッチ）"""
	if _current_bgm != "battle" and _current_bgm != "battle_final":
		return  # バトルBGM以外は操作しない
	
	var target_bgm = "battle_final" if _bgm_final_round else "battle"
	var target_pitch = TEMPO_UP_PITCH if _bgm_tempo_up else 1.0
	
	# BGMファイル切替が必要か
	var needs_switch = (
		(_bgm_final_round and _current_bgm == "battle") or
		(not _bgm_final_round and _current_bgm == "battle_final")
	)
	
	if needs_switch:
		_crossfade_to(target_bgm, CROSSFADE_DURATION)
	
	# ピッチ変更（クロスフェード中は完了後に変更）
	if not _bgm_in_crossfade:
		_tween_pitch(target_pitch, PITCH_TWEEN_DURATION)

func _crossfade_to(bgm_name: String, duration: float):
	"""2つのAudioStreamPlayerを使ったクロスフェード"""
	if _bgm_in_crossfade:
		return
	_bgm_in_crossfade = true
	
	var path = BGM_PATHS.get(bgm_name)
	if not path:
		_bgm_in_crossfade = false
		return
	var res = load(path)
	if not res:
		_bgm_in_crossfade = false
		return
	
	var target_vol = _bgm_volume_to_db(bgm_volume)
	
	# 新BGMをPlayer2で再生開始（フェードイン用に-80dBから）
	_bgm_player2.stream = res
	_bgm_player2.volume_db = -80.0
	_bgm_player2.pitch_scale = _bgm_player.pitch_scale  # 現在のピッチを継承
	_bgm_player2.play()
	
	# クロスフェード：Player1をフェードアウト, Player2をフェードイン
	var tween = _create_tween()
	tween.parallel().tween_property(_bgm_player, "volume_db", -80.0, duration)
	tween.parallel().tween_property(_bgm_player2, "volume_db", target_vol, duration)
	tween.tween_callback(self, "_on_crossfade_done", [bgm_name])

func _on_crossfade_done(bgm_name: String):
	"""クロスフェード完了処理：Player2の状態をPlayer1に移行"""
	_bgm_player.stop()
	
	# Player2 → Player1 にストリームと状態を移行
	_bgm_player.stream = _bgm_player2.stream
	_bgm_player.volume_db = _bgm_player2.volume_db
	_bgm_player.pitch_scale = _bgm_player2.pitch_scale
	if _bgm_player2.playing:
		_bgm_player.play()
	_bgm_player2.stop()
	
	_current_bgm = bgm_name
	_bgm_in_crossfade = false
	
	# クロスフェード後にピッチ状態を再適用（テンポアップ要求があれば）
	if _bgm_tempo_up:
		_tween_pitch(TEMPO_UP_PITCH, PITCH_TWEEN_DURATION)

func _tween_pitch(target: float, duration: float):
	"""アクティブなBGMプレイヤーのピッチをスムーズに変更"""
	var active = _bgm_player if _bgm_player.playing else _bgm_player2
	if not active.playing:
		return
	var tween = _create_tween()
	tween.tween_property(active, "pitch_scale", target, duration)

# ---- 音量設定 ----

func set_bgm_volume(val: float):
	bgm_volume = clamp(val, 0.0, 1.0)
	if _bgm_player:
		_bgm_player.volume_db = _bgm_volume_to_db(bgm_volume)
	if _bgm_player2:
		_bgm_player2.volume_db = _bgm_volume_to_db(bgm_volume)

func set_se_volume(val: float):
	se_volume = clamp(val, 0.0, 1.0)

func set_master_volume(val: float):
	master_volume = clamp(val, 0.0, 1.0)
	# マスター音量は AudioServer で設定
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), _linear_to_db(master_volume))

# ---- 内部ヘルパー ----

func _get_idle_se_player() -> AudioStreamPlayer:
	"""未使用のSEプレイヤーを返す"""
	for p in _se_players:
		if not p.playing:
			return p
	return null

func _se_volume_to_db(vol: float) -> float:
	return _linear_to_db(clamp(vol, 0.001, 1.0) * se_volume * master_volume)

func _bgm_volume_to_db(vol: float) -> float:
	return _linear_to_db(clamp(vol, 0.001, 1.0) * bgm_volume * master_volume)

static func _linear_to_db(linear: float) -> float:
	if linear <= 0.0:
		return -80.0
	return 20.0 * log(linear) / log(10.0)

func _create_tween():
	var tween = Tween.new()
	add_child(tween)
	return tween

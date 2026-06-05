#!/usr/bin/env python3
"""
StickFighter BGM生成スクリプト
簡易的なループBGMを生成します。
"""
import struct
import math
import wave
import os
import random

SAMPLE_RATE = 44100
MAX_AMP = 32767
BPM = 140
BEAT_LEN = 60.0 / BPM

def generate_wav(filepath, samples, volume=0.5):
    """サンプルデータをWAVファイルとして保存"""
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    with wave.open(filepath, 'w') as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        max_val = max(abs(s) for s in samples) or 1
        data = []
        for s in samples:
            s = int((s / max_val) * MAX_AMP * volume)
            s = max(-32768, min(32767, s))
            data.append(struct.pack('<h', s))
        wav.writeframes(b''.join(data))
    print(f"  Generated: {filepath} ({len(samples)/SAMPLE_RATE:.1f}s)")

def generate_loop(duration_sec, note_func, volume=0.5):
    """ループ可能なBGMを生成"""
    n = int(SAMPLE_RATE * duration_sec)
    samples = [0.0] * n
    t = [i / SAMPLE_RATE for i in range(n)]
    
    for i in range(n):
        samples[i] = note_func(i, t[i])
    
    # ループの継ぎ目をフェード処理
    fade_len = int(SAMPLE_RATE * 0.01)  # 10ms
    for i in range(fade_len):
        fade = i / fade_len
        samples[i] *= fade
        samples[n - 1 - i] *= fade
    
    return samples

# ---- BGM生成関数 ----

def gen_menu_bgm():
    """メニューBGM - 静かで神秘的なループ"""
    dur = 8.0
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    s = [0.0] * n
    
    for i in range(n):
        val = 0.0
        # パッド風コード進行
        chords = [
            (261.63, 329.63, 392.00),  # C
            (220.00, 277.18, 329.63),  # Am
            (174.61, 220.00, 261.63),  # F
            (196.00, 246.94, 293.66),  # G
        ]
        chord_idx = int(t[i] / 2.0) % len(chords)
        chord = chords[chord_idx]
        
        for freq in chord:
            val += math.sin(2 * math.pi * freq * t[i]) * 0.08
            # 倍音
            val += math.sin(2 * math.pi * freq * 2 * t[i]) * 0.03
        
        # ゆっくりとしたうねり
        val *= 0.5 + 0.5 * math.sin(2 * math.pi * 0.25 * t[i])
        
        # パッド感（サイン波のアタック/リリース）
        val *= 1.0 - math.exp(-4 * (t[i] % 0.5))
        val *= math.exp(-2 * ((dur - t[i]) if (dur - t[i]) < 0.5 else 0))
        
        s[i] = val
    
    generate_wav("audio/bgm/menu.wav", s, 0.4)

def gen_charselect_bgm():
    """キャラ選択BGM - アップビートなループ"""
    dur = 8.0
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    s = [0.0] * n
    
    for i in range(n):
        val = 0.0
        beat = t[i] / BEAT_LEN
        
        # ベースライン
        bass_notes = [130.81, 146.83, 174.61, 196.00, 174.61, 146.83, 130.81, 110.00]
        bass_idx = int(beat / 2) % len(bass_notes)
        bass_freq = bass_notes[bass_idx]
        bass_env = 1.0 - (beat % 1.0)  # 減衰
        if bass_env > 0:
            val += math.sin(2 * math.pi * bass_freq * t[i]) * 0.15 * bass_env
        
        # コードパッド
        chord_freqs = [(261.63, 329.63, 392.00), (293.66, 369.99, 440.00),
                       (329.63, 415.30, 493.88), (392.00, 493.88, 587.33)]
        chord_idx = int(beat / 4) % len(chord_freqs)
        for freq in chord_freqs[chord_idx]:
            val += math.sin(2 * math.pi * freq * t[i]) * 0.06
        
        # リズム（ハイハット風ノイズ）
        if int(beat) % 2 == 0:
            noise = (random.random() * 2 - 1) * 0.04
            noise *= max(0, 1 - 4 * (beat % 1.0))
            val += noise
        
        s[i] = val
    
    generate_wav("audio/bgm/charselect.wav", s, 0.45)

def gen_battle_bgm():
    """バトルBGM - 激しいビートループ"""
    dur = 8.0
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    s = [0.0] * n
    
    for i in range(n):
        val = 0.0
        beat = t[i] / BEAT_LEN
        
        # キックドラム（低域パルス）
        if int(beat) % 4 == 0:
            kick_t = beat % 1.0
            if kick_t < 0.15:
                kick = math.sin(2 * math.pi * 60 * t[i]) * 0.3
                kick *= 1 - kick_t / 0.15
                val += kick
        
        # スネア（ノイズ）
        if int(beat) % 4 == 2:
            snare_t = beat % 1.0
            if snare_t < 0.1:
                snare = (random.random() * 2 - 1) * 0.15
                snare *= 1 - snare_t / 0.1
                val += snare
        
        # ベースライン
        bass_notes = [98.00, 110.00, 130.81, 146.83, 130.81, 110.00, 98.00, 110.00]
        bass_idx = int(beat / 2) % len(bass_notes)
        bass_freq = bass_notes[bass_idx]
        bass_env = max(0, 1 - 2 * (beat % 1.0))
        val += math.sin(2 * math.pi * bass_freq * t[i]) * 0.12 * bass_env
        
        # リード（歪んだ高音）
        lead_notes = [392.00, 440.00, 523.25, 587.33, 523.25, 440.00, 392.00, 349.23]
        lead_idx = int(beat / 4) % len(lead_notes)
        lead_freq = lead_notes[lead_idx]
        lead_val = math.sin(2 * math.pi * lead_freq * t[i])
        # 矩形波近似で歪み感
        lead_val = max(-0.5, min(0.5, lead_val * 2))
        lead_env = 0.5 + 0.5 * math.sin(2 * math.pi * 0.5 * t[i])
        val += lead_val * 0.08 * lead_env
        
        # ハイハット
        if int(beat * 2) % 2 == 0:
            hat_t = (beat * 2) % 1.0
            if hat_t < 0.05:
                hat = (random.random() * 2 - 1) * 0.03
                hat *= 1 - hat_t / 0.05
                val += hat
        
        s[i] = val
    
    generate_wav("audio/bgm/battle.wav", s, 0.5)

def gen_battle_final_bgm():
    """最終ラウンドBGM - より激しいバトルBGM（通常版の強化版）"""
    dur = 8.0
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    s = [0.0] * n
    
    for i in range(n):
        val = 0.0
        beat = t[i] / BEAT_LEN
        
        # キックドラム（低域パルス） - より強く
        if int(beat) % 4 == 0:
            kick_t = beat % 1.0
            if kick_t < 0.15:
                kick = math.sin(2 * math.pi * 60 * t[i]) * 0.35
                kick *= 1 - kick_t / 0.15
                val += kick
        
        # スネア（ノイズ） - より強く、2拍目と4拍目
        if int(beat) % 4 == 2 or int(beat) % 4 == 0:
            snare_t = beat % 1.0
            if snare_t < 0.1:
                snare = (random.random() * 2 - 1) * 0.20
                snare *= 1 - snare_t / 0.1
                val += snare
        
        # ベースライン（倍音追加で重厚に）
        bass_notes = [98.00, 110.00, 130.81, 146.83, 130.81, 110.00, 98.00, 110.00]
        bass_idx = int(beat / 2) % len(bass_notes)
        bass_freq = bass_notes[bass_idx]
        bass_env = max(0, 1 - 2 * (beat % 1.0))
        val += math.sin(2 * math.pi * bass_freq * t[i]) * 0.15 * bass_env
        # ベース倍音（オクターブ下）
        val += math.sin(2 * math.pi * bass_freq * 0.5 * t[i]) * 0.08 * bass_env
        
        # リード（歪み強化） - より鋭く
        lead_notes = [392.00, 440.00, 523.25, 587.33, 523.25, 440.00, 392.00, 349.23]
        lead_idx = int(beat / 4) % len(lead_notes)
        lead_freq = lead_notes[lead_idx]
        lead_val = math.sin(2 * math.pi * lead_freq * t[i])
        # より強い矩形波近似で歪み感アップ
        lead_val = max(-0.6, min(0.6, lead_val * 2.5))
        lead_env = 0.5 + 0.5 * math.sin(2 * math.pi * 0.75 * t[i])
        val += lead_val * 0.10 * lead_env
        # リード3rdハーモニー
        third_freq = lead_freq * 1.25  # 長3度上
        third_val = math.sin(2 * math.pi * third_freq * t[i])
        third_val = max(-0.4, min(0.4, third_val * 2.0))
        val += third_val * 0.06 * lead_env
        
        # ハイハット（倍速 - 16分音符）
        if int(beat * 4) % 4 == 0:
            hat_t = (beat * 4) % 1.0
            if hat_t < 0.05:
                hat = (random.random() * 2 - 1) * 0.05
                hat *= 1 - hat_t / 0.05
                val += hat
        
        # クラッシュシンバル（1小節目の頭）
        bar_start = (int(beat) // 4) * 4
        if int(beat) % 8 == 0:
            crash_t = beat % 1.0
            if crash_t < 0.3:
                crash = (random.random() * 2 - 1) * 0.12
                crash *= 1 - crash_t / 0.3
                val += crash
        
        # フィルイン（4小節目後半）
        if int(beat) % 16 >= 12 and int(beat) % 16 < 15:
            fill_t = beat % 1.0
            if fill_t < 0.08:
                fill = math.sin(2 * math.pi * 200 * t[i]) * 0.08
                fill *= 1 - fill_t / 0.08
                val += fill
        
        s[i] = val
    
    generate_wav("audio/bgm/battle_final.wav", s, 0.55)

def gen_result_bgm():
    """リザルトBGM - シンプルなファンファーレ風"""
    dur = 4.0
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    s = [0.0] * n
    
    for i in range(n):
        val = 0.0
        
        # ファンファーレ風メロディ
        if t[i] < 1.0:
            freq = 523.25  # C5
        elif t[i] < 2.0:
            freq = 659.25  # E5
        elif t[i] < 3.0:
            freq = 783.99  # G5
        else:
            freq = 1046.50  # C6
        
        mel = math.sin(2 * math.pi * freq * t[i])
        mel_env = min(1.0, 4 * t[i]) * math.exp(-0.5 * ((t[i] % 1.0)))
        val += mel * 0.15 * mel_env
        
        # 伴奏（三度下）
        val += math.sin(2 * math.pi * freq * 0.8 * t[i]) * 0.08 * mel_env
        
        # パッド
        chord = (261.63, 329.63, 392.00)
        for cf in chord:
            val += math.sin(2 * math.pi * cf * t[i]) * 0.04
        
        s[i] = val
    
    generate_wav("audio/bgm/result.wav", s, 0.4)


def main():
    print("=== StickFighter BGM生成 ===")
    random.seed(42)
    
    gen_menu_bgm()
    gen_charselect_bgm()
    gen_battle_bgm()
    gen_battle_final_bgm()
    gen_result_bgm()
    
    print("=== Done! ===")

if __name__ == "__main__":
    main()

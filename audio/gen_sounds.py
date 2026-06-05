#!/usr/bin/env python3
"""
StickFighter 効果音生成スクリプト
格闘ゲームに適した効果音をプログラムで生成します。
"""
import struct
import math
import wave
import os
import random

SAMPLE_RATE = 44100
MAX_AMP = 32767  # 16-bit PCM

def generate_wav(filename, samples, volume=0.5):
    """サンプルデータをWAVファイルとして保存"""
    filepath = os.path.join(os.path.dirname(__file__), filename)
    with wave.open(filepath, 'w') as wav:
        wav.setnchannels(1)  # モノラル
        wav.setsampwidth(2)  # 16-bit
        wav.setframerate(SAMPLE_RATE)
        # クリッピング防止
        max_val = max(abs(s) for s in samples) or 1
        data = []
        for s in samples:
            s = int((s / max_val) * MAX_AMP * volume)
            s = max(-32768, min(32767, s))
            data.append(struct.pack('<h', s))
        wav.writeframes(b''.join(data))
    print(f"  Generated: {filepath}")

# ---- サウンド生成関数 ----

def gen_cursor_move():
    """カーソル移動 - 短いクリック"""
    dur = 0.05
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [1.0 - i/n for i in range(n)]
    s = [math.sin(2 * math.pi * 800 * t[i]) * env[i] for i in range(n)]
    generate_wav("se/cursor_move.wav", s, 0.4)

def gen_cursor_ok():
    """決定音 - 明るい二音"""
    dur = 0.15
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-5 * t[i]) for i in range(n)]
    s = []
    for i in range(n):
        freq = 1200 if t[i] < dur/2 else 1600
        val = math.sin(2 * math.pi * freq * t[i]) * env[i]
        s.append(val)
    generate_wav("se/cursor_ok.wav", s, 0.5)

def gen_cursor_cancel():
    """キャンセル音 - 低めの下降音"""
    dur = 0.12
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-8 * t[i]) for i in range(n)]
    s = [math.sin(2 * math.pi * (600 - 200 * t[i]/dur) * t[i]) * env[i] for i in range(n)]
    generate_wav("se/cursor_cancel.wav", s, 0.4)

def gen_hit_light():
    """弱攻撃ヒット - 短いノイズ"""
    dur = 0.08
    n = int(SAMPLE_RATE * dur)
    env = [1.0 - i/n for i in range(n)]
    s = [(random.random() * 2 - 1) * env[i] for i in range(n)]
    generate_wav("se/hit_light.wav", s, 0.5)

def gen_hit_medium():
    """中攻撃ヒット - ノイズ+トーン"""
    dur = 0.12
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-10 * t[i]) for i in range(n)]
    s = []
    for i in range(n):
        noise = (random.random() * 2 - 1) * 0.6
        tone = math.sin(2 * math.pi * 150 * t[i]) * 0.4
        s.append((noise + tone) * env[i])
    generate_wav("se/hit_medium.wav", s, 0.6)

def gen_hit_heavy():
    """強攻撃ヒット - 重い衝撃"""
    dur = 0.2
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-8 * t[i]) for i in range(n)]
    s = []
    for i in range(n):
        noise = (random.random() * 2 - 1) * 0.4
        tone1 = math.sin(2 * math.pi * 80 * t[i]) * 0.3
        tone2 = math.sin(2 * math.pi * 200 * t[i]) * 0.3
        s.append((noise + tone1 + tone2) * env[i])
    generate_wav("se/hit_heavy.wav", s, 0.7)

def gen_hit_special():
    """必殺技ヒット - 強調された衝撃"""
    dur = 0.25
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-6 * t[i]) for i in range(n)]
    s = []
    for i in range(n):
        noise = (random.random() * 2 - 1) * 0.3
        tone1 = math.sin(2 * math.pi * 100 * t[i]) * 0.3
        tone2 = math.sin(2 * math.pi * 300 * t[i]) * 0.2
        tone3 = math.sin(2 * math.pi * 500 * t[i]) * 0.2
        s.append((noise + tone1 + tone2 + tone3) * env[i])
    generate_wav("se/hit_special.wav", s, 0.7)

def gen_block():
    """ガード音 - 金属的な高音"""
    dur = 0.1
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-15 * t[i]) for i in range(n)]
    s = []
    for i in range(n):
        tone1 = math.sin(2 * math.pi * 1800 * t[i]) * 0.5
        tone2 = math.sin(2 * math.pi * 2400 * t[i]) * 0.3
        noise = (random.random() * 2 - 1) * 0.2
        s.append((tone1 + tone2 + noise) * env[i])
    generate_wav("se/block.wav", s, 0.4)

def gen_ko():
    """KO音 - 下降する重い音"""
    dur = 0.6
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [1.0 - math.exp(-10 * t[i]) for i in range(n)]
    s = []
    for i in range(n):
        freq = 400 - 300 * (t[i] / dur)
        tone = math.sin(2 * math.pi * freq * t[i]) * 0.5
        noise = (random.random() * 2 - 1) * 0.3 * (1 - t[i]/dur)
        s.append((tone + noise) * env[i])
    generate_wav("se/ko.wav", s, 0.8)

def gen_jump():
    """ジャンプ音 - 上昇トーン"""
    dur = 0.15
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-5 * t[i]) for i in range(n)]
    s = [math.sin(2 * math.pi * (300 + 500 * t[i]/dur) * t[i]) * env[i] for i in range(n)]
    generate_wav("se/jump.wav", s, 0.4)

def gen_round_start():
    """ラウンド開始 - ファンファーレ風"""
    dur = 0.5
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [min(1.0, 4 * t[i]) * max(0, 1 - t[i]/dur) for i in range(n)]
    s = []
    for i in range(n):
        if t[i] < 0.15:
            freq = 600
        elif t[i] < 0.3:
            freq = 800
        else:
            freq = 1000
        tone = math.sin(2 * math.pi * freq * t[i]) * 0.4
        tone2 = math.sin(2 * math.pi * freq * 1.5 * t[i]) * 0.2
        s.append((tone + tone2) * env[i])
    generate_wav("se/round_start.wav", s, 0.5)

def gen_round_end():
    """ラウンド終了 - 短い終了音"""
    dur = 0.3
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-4 * t[i]) for i in range(n)]
    s = [math.sin(2 * math.pi * (500 - 300 * t[i]/dur) * t[i]) * env[i] for i in range(n)]
    generate_wav("se/round_end.wav", s, 0.5)

def gen_drive_impact():
    """ドライブインパクト - 重低音+ノイズ"""
    dur = 0.35
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-5 * t[i]) for i in range(n)]
    s = []
    for i in range(n):
        tone1 = math.sin(2 * math.pi * 60 * t[i]) * 0.4
        tone2 = math.sin(2 * math.pi * 120 * t[i]) * 0.3
        noise = (random.random() * 2 - 1) * 0.3 * math.exp(-3 * t[i])
        s.append((tone1 + tone2 + noise) * env[i])
    generate_wav("se/drive_impact.wav", s, 0.8)

def gen_drive_parry():
    """ドライブパーリー - 高めのチャリン音"""
    dur = 0.15
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-12 * t[i]) for i in range(n)]
    s = []
    for i in range(n):
        tone1 = math.sin(2 * math.pi * 2000 * t[i]) * 0.4
        tone2 = math.sin(2 * math.pi * 3000 * t[i]) * 0.3
        s.append((tone1 + tone2) * env[i])
    generate_wav("se/drive_parry.wav", s, 0.4)

def gen_drive_rush():
    """ドライブラッシュ - 風切り音"""
    dur = 0.2
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-8 * t[i]) for i in range(n)]
    s = []
    for i in range(n):
        noise = (random.random() * 2 - 1) * 0.6
        tone = math.sin(2 * math.pi * (200 + 800 * t[i]/dur) * t[i]) * 0.4
        s.append((noise + tone) * env[i])
    generate_wav("se/drive_rush.wav", s, 0.5)

def gen_super_flash():
    """スーパーアート発動 - 煌びやかな音"""
    dur = 0.4
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-4 * t[i]) for i in range(n)]
    s = []
    for i in range(n):
        freq = 800 + 1200 * (t[i] / dur)
        tone1 = math.sin(2 * math.pi * freq * t[i]) * 0.3
        tone2 = math.sin(2 * math.pi * freq * 1.25 * t[i]) * 0.2
        tone3 = math.sin(2 * math.pi * freq * 1.5 * t[i]) * 0.15
        noise = (random.random() * 2 - 1) * 0.2
        s.append((tone1 + tone2 + tone3 + noise) * env[i])
    generate_wav("se/super_flash.wav", s, 0.6)

def gen_footsteps():
    """歩行音 - 軽い足音"""
    dur = 0.08
    n = int(SAMPLE_RATE * dur)
    t = [i / SAMPLE_RATE for i in range(n)]
    env = [math.exp(-30 * t[i]) for i in range(n)]
    s = [(random.random() * 2 - 1) * env[i] for i in range(n)]
    generate_wav("se/footsteps.wav", s, 0.3)


# ---- メイン ----
def main():
    print("=== StickFighter 効果音生成 ===")
    
    os.makedirs(os.path.join(os.path.dirname(__file__), "se"), exist_ok=True)
    os.makedirs(os.path.join(os.path.dirname(__file__), "bgm"), exist_ok=True)
    
    # 乱数シード固定（再現性のため）
    random.seed(42)
    
    print("Generating UI sounds...")
    gen_cursor_move()
    gen_cursor_ok()
    gen_cursor_cancel()
    
    print("Generating hit sounds...")
    gen_hit_light()
    gen_hit_medium()
    gen_hit_heavy()
    gen_hit_special()
    gen_block()
    
    print("Generating system sounds...")
    gen_ko()
    gen_jump()
    gen_round_start()
    gen_round_end()
    
    print("Generating drive system sounds...")
    gen_drive_impact()
    gen_drive_parry()
    gen_drive_rush()
    gen_super_flash()
    
    print("Generating misc sounds...")
    gen_footsteps()
    
    print("=== Done! ===")

if __name__ == "__main__":
    main()

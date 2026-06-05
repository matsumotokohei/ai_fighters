#!/bin/bash
# ============================================================
# cleanup_screenshots.sh — 不要画像ファイルの定期的クリーンアップ
# 
# 用途: 自動テスト・デバッグで蓄積したスクリーンショットを
#       定期的に削除する。WORKFLOWの開始時・終了時に実行推奨。
#
# 削除対象:
#   - プロジェクトルート直下の screenshot_*.png（24時間以上経過）
#   - screenshots/ 内の png（24時間以上経過）
#   - debug_frames/ 内の全フレーム画像（7日以上経過）
#   - bug/ 内のスクリーンショット（30日以上経過）
#
# 保存対象:
#   - 参考資料/ 内の画像（意図的に保持）
#   - 最新24時間以内のスクリーンショット
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
echo "[CLEANUP] Starting cleanup of screenshot files in: $SCRIPT_DIR"

# === 1. プロジェクトルート直下の screenshot_*.png（24時間以上）===
count_root=0
if ls "$SCRIPT_DIR"/screenshot_*.png 2>/dev/null; then
    count_root=$(find "$SCRIPT_DIR" -maxdepth 1 -name 'screenshot_*.png' -mtime +0 -type f 2>/dev/null | wc -l)
    find "$SCRIPT_DIR" -maxdepth 1 -name 'screenshot_*.png' -mtime +0 -type f -delete 2>/dev/null
    echo "[CLEANUP] Deleted $count_root old screenshot(s) from project root"
fi

# === 2. screenshots/ ディレクトリ内の png（24時間以上）===
count_screenshots=0
if [ -d "$SCRIPT_DIR/screenshots" ]; then
    count_screenshots=$(find "$SCRIPT_DIR/screenshots" -name '*.png' -mtime +0 -type f 2>/dev/null | wc -l)
    find "$SCRIPT_DIR/screenshots" -name '*.png' -mtime +0 -type f -delete 2>/dev/null
    echo "[CLEANUP] Deleted $count_screenshots old screenshot(s) from screenshots/"
fi

# === 3. debug_frames/ 内の全フレーム画像（7日以上）===
count_frames=0
if [ -d "$SCRIPT_DIR/debug_frames" ]; then
    count_frames=$(find "$SCRIPT_DIR/debug_frames" -name '*.png' -mtime +6 -type f 2>/dev/null | wc -l)
    find "$SCRIPT_DIR/debug_frames" -name '*.png' -mtime +6 -type f -delete 2>/dev/null
    # 空になったサブディレクトリを削除
    find "$SCRIPT_DIR/debug_frames" -type d -empty -delete 2>/dev/null
    echo "[CLEANUP] Deleted $count_frames old debug frame(s)"
fi

# === 4. bug/ 内のスクリーンショット（30日以上）===
count_bug=0
if [ -d "$SCRIPT_DIR/bug" ]; then
    count_bug=$(find "$SCRIPT_DIR/bug" -name '*.png' -mtime +29 -type f 2>/dev/null | wc -l)
    find "$SCRIPT_DIR/bug" -name '*.png' -mtime +29 -type f -delete 2>/dev/null
    echo "[CLEANUP] Deleted $count_bug old bug screenshot(s)"
fi

# === 5. WAV→OGG変換後、不要になった WAV ファイル（30日以上）===
count_wav=0
if [ -d "$SCRIPT_DIR/audio/se" ]; then
    count_wav=$(find "$SCRIPT_DIR/audio" -name '*.wav' -mtime +29 -type f 2>/dev/null | wc -l)
    # WAV削除はコメントアウト（必要に応じて有効化）
    # find "$SCRIPT_DIR/audio" -name '*.wav' -mtime +29 -type f -delete 2>/dev/null
    echo "[CLEANUP] Found $count_wav old WAV file(s) (keeping them for now)"
fi

total=$((count_root + count_screenshots + count_frames + count_bug))
echo "[CLEANUP] Cleanup complete! Removed $total file(s) total."

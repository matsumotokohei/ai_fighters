#!/bin/bash
# AI_Fighters - Linux (WSL) 起動スクリプト
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# 古いスクリーンショットをクリーンアップ（24時間以上経過）
if [ -f "$SCRIPT_DIR/scripts/cleanup.sh" ]; then
    bash "$SCRIPT_DIR/scripts/cleanup.sh"
fi

echo "Launching AI_Fighters (Linux)..."
"$SCRIPT_DIR/Godot_v3.6-stable_x11.64" --path "$SCRIPT_DIR"

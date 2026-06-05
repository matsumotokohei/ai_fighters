#!/bin/bash
# ============================================================
# cleanup.sh - StickFighter6 不要ファイル自動クリーンアップ
# 使用: bash scripts/cleanup.sh [--dry-run]
#   --dry-run: 削除せずに削除予定ファイルを表示
# ============================================================

DRY_RUN=false
if [ "$1" = "--dry-run" ]; then
    DRY_RUN=true
    echo "🔍 [CLEANUP] Dry-run mode: 削除は行いません"
fi

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_DIR" || exit 1

DELETED_COUNT=0
SAVED_BYTES=0

# -----------------------------------------------------------
# 1. スクリーンショット (screenshot_*.png) を削除
#    24時間以上経過したもののみ削除（直近のSSは残す）
# -----------------------------------------------------------
echo "[CLEANUP] 古いスクリーンショットをチェック中..."

while IFS= read -r -d '' f; do
    if [ "$DRY_RUN" = true ]; then
        size=$(stat -c%s "$f" 2>/dev/null || echo 0)
        echo "  [DRY-RUN] 削除予定: $f ($(( size / 1024 )) KB)"
        DELETED_COUNT=$((DELETED_COUNT + 1))
        SAVED_BYTES=$((SAVED_BYTES + size))
    else
        size=$(stat -c%s "$f" 2>/dev/null || echo 0)
        rm -f "$f"
        echo "  [DELETE] $f ($(( size / 1024 )) KB)"
        DELETED_COUNT=$((DELETED_COUNT + 1))
        SAVED_BYTES=$((SAVED_BYTES + size))
    fi
done < <(find . -maxdepth 1 -name "screenshot_*.png" -mtime +1 -print0 2>/dev/null)

# -----------------------------------------------------------
# 2. debug_frames/ の古いフレーム記録を削除（7日以上経過）
# -----------------------------------------------------------
if [ -d "debug_frames" ]; then
    echo "[CLEANUP] 古いフレーム記録をチェック中..."
    while IFS= read -r -d '' d; do
        if [ "$DRY_RUN" = true ]; then
            dirsize=$(du -sb "$d" 2>/dev/null | cut -f1)
            echo "  [DRY-RUN] 削除予定: $d ($(( dirsize / 1024 )) KB)"
        else
            dirsize=$(du -sb "$d" 2>/dev/null | cut -f1)
            rm -rf "$d"
            echo "  [DELETE] $d ($(( dirsize / 1024 )) KB)"
            DELETED_COUNT=$((DELETED_COUNT + 1))
            SAVED_BYTES=$((SAVED_BYTES + dirsize))
        fi
    done < <(find debug_frames -mindepth 1 -maxdepth 1 -type d -mtime +7 -print0 2>/dev/null)
fi

# -----------------------------------------------------------
# 3. 空のディレクトリを削除
# -----------------------------------------------------------
find . -type d -empty -delete 2>/dev/null || true

# -----------------------------------------------------------
# 結果
# -----------------------------------------------------------
SAVED_MB=$(echo "scale=2; $SAVED_BYTES / 1048576" | bc 2>/dev/null || echo "0")
if [ "$DRY_RUN" = true ]; then
    echo "[CLEANUP] Dry-run 完了: $DELETED_COUNT ファイルを削除予定 (約 $SAVED_MB MB 削減)"
else
    echo "[CLEANUP] クリーンアップ完了: $DELETED_COUNT ファイル削除 (約 $SAVED_MB MB 解放)"
fi

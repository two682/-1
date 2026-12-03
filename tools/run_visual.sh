#!/usr/bin/env bash
# 在 Jetson 桌面上跑分级可视化
#   bash tools/run_visual.sh step      # 六级依次，每级按 Enter 切换（推荐）
#   bash tools/run_visual.sh det       # 只跑检测
#   bash tools/run_visual.sh all       # 全链路
set -u
cd "$(dirname "$0")/.."
export DISPLAY=${DISPLAY:-:0}
export XAUTHORITY=${XAUTHORITY:-$HOME/.Xauthority}

STAGE=${1:-step}
FRAMES=${2:-200}
mkdir -p out
LOG="out/stage_${STAGE}_$(date +%H%M%S).log"

echo "======================================"
echo " 阶段: $STAGE"
echo " 窗口操作: Enter 下一级 / s 截图 / q 退出"
echo " 日志: $LOG"
echo "======================================"
./build/auto_aim_probe configs/hik.yaml "$STAGE" "$FRAMES" 2>&1 | tee "$LOG"
echo "已保存日志: $LOG"

#!/usr/bin/env bash
# 一键启动本地网易云音乐 API 服务（默认端口 3000）
set -euo pipefail

API_DIR="/Users/lose_sea/Documents/github/音乐API/NeteaseCloudMusicApi"
PORT="${PORT:-3000}"

if [ ! -d "$API_DIR" ]; then
  echo "❌ 未找到本地 API 目录: $API_DIR"
  exit 1
fi

if lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "✅ 端口 $PORT 已有服务在运行，无需重复启动。"
  exit 0
fi

echo "🚀 正在启动 NeteaseCloudMusicApi (http://localhost:$PORT)..."
cd "$API_DIR"
PORT="$PORT" exec node app.js

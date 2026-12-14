#!/usr/bin/env bash
# 拉取最新镜像并滚动重启
# 用法: bash scripts/update.sh
set -euo pipefail

cd "$(dirname "$0")/.."

echo "[1/2] 拉取镜像..."
docker compose pull

echo "[2/2] 重建并启动..."
docker compose up -d

docker compose ps

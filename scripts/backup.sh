#!/usr/bin/env bash
# 备份 FreshRSS：PostgreSQL 数据 + FreshRSS 数据目录
# 用法: bash scripts/backup.sh [输出目录]
set -euo pipefail

cd "$(dirname "$0")/.."
OUT_DIR="${1:-./backups}"
STAMP="$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT_DIR"

if [ -f .env ]; then
  set -a
  # shellcheck disable=SC1091
  . ./.env
  set +a
fi

DB_USER="${DB_USER:-freshrss}"
DB_BASE="${DB_BASE:-freshrss}"

echo "[1/2] 导出 PostgreSQL -> $OUT_DIR/freshrss-$STAMP.sql"
docker compose exec -T postgres pg_dump -U "$DB_USER" "$DB_BASE" > "$OUT_DIR/freshrss-$STAMP.sql"

echo "[2/2] 打包 FreshRSS 数据目录 -> $OUT_DIR/freshrss-data-$STAMP.tar.gz"
tar -czf "$OUT_DIR/freshrss-data-$STAMP.tar.gz" -C data freshrss

echo "备份完成：$OUT_DIR"

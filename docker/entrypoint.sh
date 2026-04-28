#!/bin/sh
set -eu

APP_ROOT="/app/MLGutDB-main"
RUNTIME_ROOT="${MLGUTDB_RUNTIME_DIR:-/app/runtime}"
DB_PATH="${MLGUTDB_DATABASE_PATH:-$RUNTIME_ROOT/data/mlgut.db}"
SEED_DB_PATH="${MLGUTDB_SEED_DB_PATH:-$APP_ROOT/backend/data/mlgut.db}"
UPLOAD_DIR="${MLGUTDB_UPLOAD_DIR:-$APP_ROOT/backend/uploads}"
GRAPH_SOURCE_DB="${MLGUTDB_GRAPH_SOURCE_DB:-$DB_PATH}"
SYNC_GRAPH_ON_BOOT="${MLGUTDB_SYNC_GRAPH_ON_BOOT:-true}"

mkdir -p "$(dirname "$DB_PATH")" "$UPLOAD_DIR" "$RUNTIME_ROOT"

if [ ! -f "$DB_PATH" ] && [ -f "$SEED_DB_PATH" ]; then
  echo "[bootstrap] seeding runtime database: $DB_PATH"
  cp "$SEED_DB_PATH" "$DB_PATH"
fi

export MLGUTDB_DATABASE_PATH="$DB_PATH"
export MLGUTDB_UPLOAD_DIR="$UPLOAD_DIR"
export MLGUTDB_GRAPH_SOURCE_DB="$GRAPH_SOURCE_DB"
export MLGUTDB_FRONTEND_DIST="${MLGUTDB_FRONTEND_DIST:-$APP_ROOT/dist}"

cd "$APP_ROOT"

if [ "$SYNC_GRAPH_ON_BOOT" = "true" ]; then
  echo "[bootstrap] waiting for Neo4j"
  python backend/scripts/deploy/wait_for_neo4j.py

  echo "[bootstrap] exporting graph CSV from SQLite"
  python backend/scripts/graph/export_graph_csv.py

  echo "[bootstrap] loading graph into Neo4j"
  python backend/scripts/graph/load_to_neo4j.py
fi

exec gunicorn backend.wsgi:app \
  --bind "0.0.0.0:${PORT:-5001}" \
  --workers "${GUNICORN_WORKERS:-2}" \
  --threads "${GUNICORN_THREADS:-4}" \
  --timeout "${GUNICORN_TIMEOUT:-180}"

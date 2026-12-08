#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/eval-index-bad.XXXXXX")
trap 'rm -rf "$TMP_DIR"' EXIT

mkdir -p "$TMP_DIR/reports"
cat > "$TMP_DIR/reports/good.json" <<'JSON'
{"name":"good-run","score":1,"status":"pass","date":"2025-02-01"}
JSON
printf '{broken\n' > "$TMP_DIR/reports/bad.json"

"$ROOT_DIR/bin/eval-index" --reports "$TMP_DIR/reports" --out "$TMP_DIR/index.html" > "$TMP_DIR/out.txt" 2> "$TMP_DIR/err.txt"
grep -Fq 'good-run' "$TMP_DIR/index.html"
if grep -Fq 'bad.json' "$TMP_DIR/index.html"; then
  printf 'malformed report leaked into index\n' >&2
  exit 1
fi
grep -Fq 'skipping malformed report' "$TMP_DIR/err.txt"
printf 'bad report test passed\n'

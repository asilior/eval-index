#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TMP_DIR=$(mktemp -d "${TMPDIR:-/tmp}/eval-index-test.XXXXXX")
trap 'rm -rf "$TMP_DIR"' EXIT

fail() {
  printf 'not ok - %s\n' "$1" >&2
  exit 1
}

ok() {
  printf 'ok - %s\n' "$1"
}

mkdir -p "$TMP_DIR/reports"
cat > "$TMP_DIR/eval-index.toml" <<'TOML'
reports_dir = "reports"
out_file = "index.html"
title = "Fixture evals"
include_pending = false
TOML

cat > "$TMP_DIR/reports/pass.json" <<'JSON'
{
  "name": "retrieval-smoke",
  "score": 0.91,
  "status": "pass",
  "date": "2025-01-12"
}
JSON

cat > "$TMP_DIR/reports/pending.json" <<'JSON'
{
  "name": "nightly-pending",
  "score": 0.42,
  "status": "pending",
  "date": "2025-01-13"
}
JSON

"$ROOT_DIR/bin/eval-index" --help > "$TMP_DIR/help.txt"
grep -Fq 'usage: eval-index' "$TMP_DIR/help.txt" || fail 'help text missing'
ok 'help text'

"$ROOT_DIR/bin/eval-index" --config "$TMP_DIR/eval-index.toml" --reports "$TMP_DIR/reports" --out "$TMP_DIR/index.html" > "$TMP_DIR/run.txt"
grep -Fq 'Fixture evals' "$TMP_DIR/index.html" || fail 'title missing'
grep -Fq 'retrieval-smoke' "$TMP_DIR/index.html" || fail 'pass report missing'
if grep -Fq 'nightly-pending' "$TMP_DIR/index.html"; then
  fail 'pending report should be hidden'
fi
ok 'default pending filter'

"$ROOT_DIR/bin/eval-index" --config "$TMP_DIR/eval-index.toml" --reports "$TMP_DIR/reports" --out "$TMP_DIR/index.html" --include-pending > /dev/null
grep -Fq 'nightly-pending' "$TMP_DIR/index.html" || fail 'pending report missing with flag'
ok 'include pending flag'

set +e
"$ROOT_DIR/bin/eval-index" --bogus > /dev/null 2>&1
code=$?
set -e
[[ $code -eq 2 ]] || fail "bad flag exit code: $code"
ok 'bad flag exits 2'

printf 'all tests passed\n'

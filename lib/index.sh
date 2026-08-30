# shellcheck shell=bash

REPORTS_DIR="examples/reports"
OUT_FILE="index.html"
TITLE="Local eval reports"
INCLUDE_PENDING="false"
REPORT_COUNT=0

trim() {
  local value=$1
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

load_config() {
  local file=$1
  local line key value
  if [[ ! -f "$file" ]]; then
    printf 'config not found: %s\n' "$file" >&2
    return 1
  fi
  while IFS= read -r line || [[ -n "$line" ]]; do
    line=${line%%#*}
    line=$(trim "$line")
    if [[ -z "$line" ]]; then
      continue
    fi
    if [[ "$line" != *=* ]]; then
      printf 'invalid config line: %s\n' "$line" >&2
      return 1
    fi
    key=$(trim "${line%%=*}")
    value=$(trim "${line#*=}")
    value=$(printf '%s' "$value" | tr -d '"')
    case "$key" in
      reports_dir) REPORTS_DIR=$value ;;
      out_file) OUT_FILE=$value ;;
      title) TITLE=$value ;;
      include_pending)
        case "$value" in
          true|false) INCLUDE_PENDING=$value ;;
          *) printf 'include_pending must be true or false\n' >&2; return 1 ;;
        esac
        ;;
      "") ;;
      *) printf 'unknown config key: %s\n' "$key" >&2; return 1 ;;
    esac
  done < "$file"
}

html_escape() {
  local text=$1
  text=${text//&/&amp;}
  text=${text//</&lt;}
  text=${text//>/&gt;}
  printf '%s' "$text"
}

json_field() {
  local json=$1
  local key=$2
  printf '%s' "$json" | tr ',' '\n' | grep -F "$key" | head -n 1 | cut -d: -f2- | tr -d '" ' || true
}

validate_settings() {
  if [[ ! -d "$REPORTS_DIR" ]]; then
    printf 'report directory not found: %s\n' "$REPORTS_DIR" >&2
    return 1
  fi
  if [[ -z "$OUT_FILE" ]]; then
    printf 'output file is empty\n' >&2
    return 1
  fi
  if [[ "$INCLUDE_PENDING" != "true" && "$INCLUDE_PENDING" != "false" ]]; then
    printf 'include_pending must be true or false\n' >&2
    return 1
  fi
}

build_index() {
  local tmp report body name score status date row
  tmp=$(mktemp "${TMPDIR:-/tmp}/eval-index.XXXXXX")
  trap 'rm -f "$tmp"' RETURN
  : > "$tmp"
  REPORT_COUNT=0
  while IFS= read -r report; do
    if [[ -z "$report" ]]; then
      continue
    fi
    body=$(<"$report")
    if [[ "$body" != *'{'* || "$body" != *'}'* ]]; then
      printf 'skipping malformed report: %s\n' "$report" >&2
      continue
    fi
    name=$(json_field "$body" name)
    score=$(json_field "$body" score)
    status=$(json_field "$body" status)
    date=$(json_field "$body" date)
    if [[ -z "$name" ]]; then
      name=$(basename "$report")
    fi
    if [[ -z "$status" ]]; then
      status="unknown"
    fi
    if [[ "$status" == "pending" && "$INCLUDE_PENDING" != "true" ]]; then
      continue
    fi
    row="<tr><td>$(html_escape "$name")</td><td>$(html_escape "$score")</td><td>$(html_escape "$status")</td><td>$(html_escape "$date")</td></tr>"
    printf '%s\n' "$row" >> "$tmp"
    REPORT_COUNT=$((REPORT_COUNT + 1))
  done < <(find "$REPORTS_DIR" -type f -name '*.json' | LC_ALL=C sort)
  mkdir -p "$(dirname "$OUT_FILE")"
  {
    cat <<HTML
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>$(html_escape "$TITLE")</title>
  <style>
    body { font-family: system-ui, sans-serif; margin: 2rem; color: #202124; }
    table { border-collapse: collapse; width: 100%; }
    th, td { border-bottom: 1px solid #dadce0; padding: 0.5rem; text-align: left; }
    th { background: #f1f3f4; }
  </style>
</head>
<body>
<h1>$(html_escape "$TITLE")</h1>
<table>
<thead><tr><th>Name</th><th>Score</th><th>Status</th><th>Date</th></tr></thead>
<tbody>
HTML
    cat "$tmp"
    cat <<HTML
</tbody>
</table>
</body>
</html>
HTML
  } > "$OUT_FILE"
}

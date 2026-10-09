# eval-index

Static index page for local evaluation reports. Point it at a directory of flat JSON report files and get one HTML page with scores, status, and dates. No server, no database.

## Quick start

```sh
cp conf/eval-index.toml ./eval-index.toml
bin/eval-index --config ./eval-index.toml --reports ./reports --out ./index.html
```

Open `index.html` in a browser. The command is idempotent: it rewrites the output file and leaves reports untouched.

## Flags

| Flag | Default | Meaning |
| --- | --- | --- |
| `--config PATH` | `conf/eval-index.toml` | TOML settings file |
| `--reports DIR` | from config | Directory containing `*.json` reports |
| `--out FILE` | from config | HTML output path |
| `--title TEXT` | from config | Page heading |
| `--include-pending` | config value | Include reports whose status is `pending` |
| `-h`, `--help` | | Print usage and exit 0 |

Flags override values loaded from the config file.

## Report shape

Each report is a flat JSON object. Missing fields become empty cells.

```json
{
  "name": "retrieval-smoke",
  "score": 0.91,
  "status": "pass",
  "date": "2025-01-12"
}
```

## Config

```toml
reports_dir = "examples/reports"
out_file = "index.html"
title = "Local eval reports"
include_pending = false
```

Values are strings, except `include_pending`, which is a boolean.

## Sample output

```text
$ bin/eval-index --reports examples/reports --out /tmp/eval.html
wrote /tmp/eval.html (1 report)
$ grep -o '<td>retrieval-smoke</td>' /tmp/eval.html
<td>retrieval-smoke</td>
```

## Exit codes

| Code | Meaning |
| --- | --- |
| `0` | Index written |
| `1` | Report directory or config could not be read |
| `2` | Invalid flag or invalid config value |

## Tests

```sh
tests/run.sh
```

The test harness builds a temporary report tree, runs the entrypoint, and checks the generated HTML. It also covers help output and a malformed report file.

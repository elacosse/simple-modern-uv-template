#!/usr/bin/env bash
set -euo pipefail

# Preserve caller PATH precedence (so custom/test binaries win) while ensuring
# common user/Homebrew install locations are discoverable in non-login shells.
export PATH="$PATH:$HOME/.local/bin:/opt/homebrew/bin"

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ -x "$PROJECT_ROOT/.venv/bin/python" ]]; then
  PYTHON_BIN="$PROJECT_ROOT/.venv/bin/python"
elif command -v python3 >/dev/null 2>&1; then
  PYTHON_BIN="python3"
else
  echo "Error: Python 3.11+ is required to run devtools/review.sh." >&2
  exit 2
fi

exec "$PYTHON_BIN" "$PROJECT_ROOT/devtools/review.py" "$PROJECT_ROOT" "$@"

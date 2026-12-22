#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"
PORT="${PORT:-8080}"

"$SCRIPT_DIR/build.sh"

echo ""
echo "Serving dist/ at http://127.0.0.1:${PORT}"
echo "Stylus live-reload URLs:"
for f in "$DIST_DIR"/*.user.css; do
  [[ -e "$f" ]] || continue
  echo "  - http://127.0.0.1:${PORT}/$(basename "$f")"
done
echo ""

if command -v caddy >/dev/null 2>&1; then
  exec caddy file-server --root "$DIST_DIR" --listen "127.0.0.1:${PORT}"
elif command -v npx >/dev/null 2>&1; then
  exec npx --yes serve "$DIST_DIR" -l "tcp://127.0.0.1:${PORT}"
else
  echo "Error: Neither 'caddy' nor 'npx' is installed." >&2
  echo "Install Caddy or Node.js (for npx serve) to serve dist/ locally." >&2
  exit 1
fi

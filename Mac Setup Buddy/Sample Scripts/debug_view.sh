#!/bin/sh
# Debug helper: run a view and tee output to debug_output.log
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=app-path.sh
. "$SCRIPT_DIR/app-path.sh"

VIEW=${1:--welcome-screen}
if [ "$#" -gt 0 ]; then
  shift
fi

echo "=== DEBUG MODE ==="
echo "View: $VIEW"
echo "Arguments: $*"
echo "Binary: $APP"
echo "=================="

"$APP" "$VIEW" "$@" 2>&1 | tee debug_output.log

echo "Exit code: $?"

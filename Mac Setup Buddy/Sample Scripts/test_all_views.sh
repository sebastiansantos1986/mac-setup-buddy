#!/bin/sh
# Briefly open each mapped screen. Requires a built app.
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=app-path.sh
. "$SCRIPT_DIR/app-path.sh"

echo "Testing Mac Setup Buddy Views..."
echo "Binary: $APP"

views="
-welcome-screen
-email-prompt
-jamf-policy --simulate
-aad-progress
-completion
-notification
-user-info
"

echo "$views" | while IFS= read -r view; do
  [ -z "$view" ] && continue
  echo "Testing: $view"
  # Intentionally unquoted so a view can include flags such as --simulate.
  # shellcheck disable=SC2086
  "$APP" $view --enable-blur &
  pid=$!
  sleep 5
  kill "$pid" 2>/dev/null || true
  wait "$pid" 2>/dev/null || true
done

echo "All views tested!"

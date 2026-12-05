#!/bin/sh
# Example: notification screen
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=app-path.sh
. "$SCRIPT_DIR/app-path.sh"

# Basic notification
"$APP" -notification

# Custom notification
"$APP" -notification \
  --enable-blur \
  -title "Security Update Required" \
  -message "Critical security patches are available" \
  -icon "exclamationmark.shield.fill" \
  -buttons "Update Now,Remind Later"

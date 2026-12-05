#!/bin/sh
# Example: Jamf policy progress
# Add --simulate to preview the UI without running policies.
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=app-path.sh
. "$SCRIPT_DIR/app-path.sh"

# Basic JAMF installation progress
"$APP" -jamf-policy --simulate

# Full JAMF monitoring (runs real policies; requires root)
# "$APP" -jamf-policy \
#   --enable-blur \
#   -title "Installing Required Software" \
#   -subtitle "JAMF Policy Execution" \
#   -enableLogMonitor true \
#   -autoCloseDelay 5 \
#   -showCountdown true \
#   -width 800 \
#   -height 600

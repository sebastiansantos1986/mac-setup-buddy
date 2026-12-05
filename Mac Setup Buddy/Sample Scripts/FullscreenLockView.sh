#!/bin/sh
# Example: this flag is not mapped in CommandLineParser; kept as a reference.
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=app-path.sh
. "$SCRIPT_DIR/app-path.sh"

# "$APP" -fullscreen-lock --enable-blur \
#   -title "Security Compliance Check" \
#   -message "Verifying device compliance..."
echo "Fullscreen lock is not a mapped screen. Use --screen welcome or another documented flag."
echo "Binary: $APP"

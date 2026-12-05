#!/bin/sh
# Example: success / user-info screen
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=app-path.sh
. "$SCRIPT_DIR/app-path.sh"

# Basic success view
"$APP" -user-info

# Success with email
"$APP" -user-info \
  -email "user@example.com"

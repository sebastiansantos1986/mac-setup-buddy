#!/bin/sh
# Example: email prompt
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=app-path.sh
. "$SCRIPT_DIR/app-path.sh"

# Basic email prompt
"$APP" -email-prompt

# Email prompt with custom messaging
"$APP" -email-prompt \
  -background solid \
  -title "User Authentication" \
  -message "Please enter your corporate email address" \
  -placeholder "username@example.com" \
  -width 650 \
  -height 500

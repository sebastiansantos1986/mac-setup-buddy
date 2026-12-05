#!/bin/sh
# Example: Azure AD progress screen
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=app-path.sh
. "$SCRIPT_DIR/app-path.sh"

# Basic Azure AD lookup
"$APP" -aad-progress

# Customized AAD progress
"$APP" -aad-progress \
  --enable-blur \
  -message "Searching Azure Active Directory..." \
  -email "john.smith@example.com" \
  -aadIcon "magnifyingglass" \
  -progressMessage "Connecting to directory services..." \
  -cancelButton "Cancel Search" \
  -autoProgress true \
  -stepDuration 1.5 \
  -width 650 \
  -height 700

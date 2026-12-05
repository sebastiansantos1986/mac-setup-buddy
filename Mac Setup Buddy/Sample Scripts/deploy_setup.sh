#!/bin/sh
# Example production-style flow. Edit banner path and messaging for your org.
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=app-path.sh
. "$SCRIPT_DIR/app-path.sh"

BANNER="/Library/Management/Banner/banner.png"

# Step 1: Welcome
"$APP" -welcome-screen \
  --enable-blur \
  -banner "$BANNER" \
  -title "Mac Setup Buddy" \
  -message "Welcome! Your device will be configured for secure access."

# Step 2: Capture email
EMAIL=$("$APP" -email-prompt \
  --enable-blur \
  -banner "$BANNER" \
  -placeholder "user@example.com")

# Step 3: AAD Lookup
"$APP" -aad-progress \
  --enable-blur \
  -email "$EMAIL" \
  -autoProgress true

# Step 4: JAMF Installation (runs real policies; requires root)
"$APP" -jamf-policy \
  --enable-blur \
  -autoCloseDelay 10

# Step 5: Completion
"$APP" -completion \
  --enable-blur \
  -email "$EMAIL" \
  -userName "$(id -F)" \
  -deviceName "$(scutil --get ComputerName)" \
  -osVersion "$(sw_vers -productVersion)"

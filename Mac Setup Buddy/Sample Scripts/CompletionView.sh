#!/bin/sh
# Example: setup-complete screen
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=app-path.sh
. "$SCRIPT_DIR/app-path.sh"

# Basic completion screen
"$APP" -completion

# Full completion with user/device info
"$APP" -completion \
  --enable-blur \
  -message "Your device has been successfully configured" \
  -userName "John Smith" \
  -email "john.smith@example.com" \
  -department "Engineering" \
  -title "Senior Developer" \
  -assetTag "FP-2024-001" \
  -deviceName "MBP-JS2024" \
  -deviceModel "MacBookPro18,3" \
  -serialNumber "C02XW123H7JY" \
  -osVersion "14.5" \
  -width 950 \
  -height 700

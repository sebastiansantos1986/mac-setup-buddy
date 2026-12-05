#!/bin/sh
# Example: welcome screen
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=app-path.sh
. "$SCRIPT_DIR/app-path.sh"

# Basic welcome screen
"$APP" -welcome-screen

# Welcome with blur background
"$APP" -welcome-screen --enable-blur

# Fully customized welcome
"$APP" -welcome-screen \
  --enable-blur \
  -title "Welcome to Mac Setup Buddy" \
  -subtitle "Enterprise Security Setup" \
  -message "Hello! Let's configure your Mac for secure access." \
  -bannerTitle "Mac Setup Buddy" \
  -bannerSubtitle "Security. Simplified." \
  -welcomeIcon "shield.fill" \
  -buttonText "Begin Setup" \
  -timeEstimate "Setup takes 10-15 minutes" \
  -step1 "Verify user credentials" \
  -step2 "Register device with MDM" \
  -step3 "Install security agents" \
  -step4 "Configure network policies" \
  -width 900 \
  -height 700

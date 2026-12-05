#!/bin/sh
# Resolves the Mac Setup Buddy binary. Override with MAC_SETUP_BUDDY_APP.
#
# Installed location (see build_package.sh):
#   /Applications/Utilities/Mac Setup Buddy.app/Contents/MacOS/Mac Setup Buddy

if [ -z "${APP:-}" ]; then
  if [ -n "${MAC_SETUP_BUDDY_APP:-}" ] && [ -x "$MAC_SETUP_BUDDY_APP" ]; then
    APP="$MAC_SETUP_BUDDY_APP"
  else
    for candidate in \
      "/Applications/Utilities/Mac Setup Buddy.app/Contents/MacOS/Mac Setup Buddy" \
      "/Applications/Mac Setup Buddy.app/Contents/MacOS/Mac Setup Buddy"
    do
      if [ -x "$candidate" ]; then
        APP="$candidate"
        break
      fi
    done
  fi
fi

if [ -z "${APP:-}" ]; then
  echo "Mac Setup Buddy was not found." >&2
  echo "Build the app, or set MAC_SETUP_BUDDY_APP to the binary inside the .app bundle, for example:" >&2
  echo "  MAC_SETUP_BUDDY_APP=\"/Applications/Utilities/Mac Setup Buddy.app/Contents/MacOS/Mac Setup Buddy\"" >&2
  exit 1
fi

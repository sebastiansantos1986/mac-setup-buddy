# Mac Setup Buddy

Mac Setup Buddy is a macOS setup assistant for guided device onboarding. It gives users a clean setup flow for welcome messaging, user authentication, network readiness, software deployment, error recovery, and final device summary screens.

The app is built with SwiftUI and supports automatic Light Mode and Dark Mode styling based on the Mac's current appearance.

![Welcome screen](docs/screenshots/welcome.png)

## Highlights

- Guided onboarding flow for macOS setup
- Welcome, authentication, deployment, recovery, and completion views
- Adaptive Light Mode and Dark Mode theme
- Built-in Light Mode and Dark Mode default banner artwork
- Configurable text, app names, install items, support details, and branding
- Runtime Preview Mode for reviewing screens without running setup actions
- JSON configuration with a published schema and sample file
- Support report export from recovery and completion screens
- Config validation and Network Required gate for safer deployments
- Software deployment progress view with status cards and activity stream
- Recovery screen for retry, skip, or support handoff
- Cleaned public project naming and package script

## Screen Views

| Screen | Purpose |
| --- | --- |
| Welcome | Introduces the setup process and expected steps. |
| User Authentication | Collects the user's work email before continuing setup. |
| Software Deployment | Shows installation progress, status, and activity logs. |
| Error Recovery | Gives clear actions when an install stalls or fails. |
| Setup Complete | Summarizes user profile and device readiness. |

See [docs/SCREEN_VIEWS.md](docs/SCREEN_VIEWS.md) for the full screen gallery.

## Wiki

Project wiki pages are included in the [wiki](wiki) folder so they can be pushed to the GitHub Wiki or read directly in the repository:

- [Home](wiki/Home.md)
- [Screen Views](wiki/Screen-Views.md)
- [Configuration](wiki/Configuration.md)
- [Build and Packaging](wiki/Build-and-Packaging.md)
- [Troubleshooting](wiki/Troubleshooting.md)

## Requirements

- macOS 14.0 or later (the Xcode project, the installer preinstall script, and this README all use this minimum)
- Xcode 15 or later to build
- For real Jamf policy runs and local account creation, launch the app as root (for example from a Jamf policy or a LaunchDaemon)

## Build

Open `Mac Setup Buddy.xcodeproj` in Xcode, then build the `Mac Setup Buddy` scheme.

Command line:

```bash
xcodebuild \
  -project "Mac Setup Buddy.xcodeproj" \
  -scheme "Mac Setup Buddy" \
  -configuration Debug \
  build
```

## Preview Mode

Preview Mode opens a screen gallery for Welcome, Authentication, Deployment, Recovery, and Completion. It uses the same UI components, banner logic, and Light/Dark Mode appearance as the production screens, but it does not run installs or policies.

```bash
open "build/DerivedData/Build/Products/Debug/Mac Setup Buddy.app" --args --preview
```

You can also launch Preview Mode from the preview sample config (do not deploy this file):

```bash
open "build/DerivedData/Build/Products/Debug/Mac Setup Buddy.app" --args --config config/sample-config.preview.json
```

## Blur Background

To test the macOS blur overlay, launch any screen with blur enabled:

```bash
open "build/DerivedData/Build/Products/Debug/Mac Setup Buddy.app" --args \
  --screen welcome \
  --enable-blur
```

The legacy syntax is also supported:

```bash
open "build/DerivedData/Build/Products/Debug/Mac Setup Buddy.app" --args \
  --screen welcome \
  --background blur
```

## Popup Test Launcher

Use the included test launcher to open real popup windows with blur, good test sizes, and sample data:

```bash
./test-popups.sh
```

The launcher uses persistent blur by default. It starts the blur background once, swaps popup windows above it, and stops the blur only when the launcher exits.

You can also launch a specific popup directly:

```bash
./test-popups.sh welcome
./test-popups.sh auth
./test-popups.sh install
./test-popups.sh error
./test-popups.sh complete
```

Run every popup in sequence:

```bash
./test-popups.sh all
```

To test the older per-popup blur behavior:

```bash
PERSISTENT_BLUR=false ./test-popups.sh welcome
```

The launcher defaults to safe debug mode (`DEBUG_MODE=true`): the install screen gets `--simulate`, so it shows fake progress and runs no Jamf policies. With `DEBUG_MODE=false` the install screen runs real `jamf policy` commands, which needs root.

No client secrets are needed or used. Sign-in uses the Okta domain and the public OIDC client ID from the configuration (see [Authentication](#authentication)).

## Authentication

Sign-in is Okta only. The login screen refuses credentials unless `authentication.oktaDomain` (or `-oktaDomain`) is set. Preview Mode is the only exception.

The optional PKCE web sign-in reads the public OIDC client ID from `authentication.clientId` (or `-oktaClientId`). There is no client secret, and the app does not use Microsoft Graph.

`allowedDomains` is enforced on the login and email screens.

## Local accounts

When `userCreation.enabled` is true, a local account is created after a successful sign-in. New accounts are standard users unless `accountType` is `"admin"`.

The password is passed to OpenDirectory in-process and is never placed in a command string or in argv. Account creation requires the app to run as root. If creation fails, setup stops instead of continuing.

A later improvement is to move this into a privileged helper registered with `SMAppService` and talk to it over XPC, so the UI itself no longer needs to run as root.

## Software deployment

`-jamf-policy` runs each item with `jamf policy -event <trigger>` or `jamf policy -id <id>` (use a trigger of the form `id:123`) and waits for the real exit status. The jamf binary is auto-detected at `/usr/local/bin/jamf` or `/usr/local/jamf/bin/jamf`.

Simulated progress is used only in Preview Mode or with `--simulate`. If any item fails or is skipped, the app exits with status 1.

## Setup scripts

Script steps only run files in `/Library/Management/MacSetupBuddy/scripts`. The file and the folder must be owned by root and must not be writable by group or others. Inline `scriptContent` in a configuration is never executed and is rejected by `--validate-config` outside Preview Mode.

## JSON Configuration

The schema and sample configs live in:

- [config/mac-setup-buddy.schema.json](config/mac-setup-buddy.schema.json)
- [config/sample-config.json](config/sample-config.json) — production-safe defaults (`previewMode` and `debugMode` off; replace the example Okta domain and client ID)
- [config/sample-config.preview.json](config/sample-config.preview.json) — the same content with preview and debug turned on, for local UI review only

Use `branding.bannerImagePath` to set a custom banner. Leave it out to use the built-in adaptive Light/Dark banner.

Validate a JSON config before deploying it:

```bash
"build/DerivedData/Build/Products/Debug/Mac Setup Buddy.app/Contents/MacOS/Mac Setup Buddy" \
  --validate-config config/sample-config.json
```

Enable the Network Required gate from JSON:

```json
{
  "ui": {
    "requireNetwork": true,
    "networkCheckHosts": ["https://apple.com"]
  }
}
```

Or from the command line:

```bash
open "build/DerivedData/Build/Products/Debug/Mac Setup Buddy.app" --args \
  --require-network \
  --network-hosts https://apple.com \
  --screen welcome
```

## Support Reports

The Error Recovery and Setup Complete screens can export a JSON support report. Export Logs also writes the full activity log. Files go to the user's Desktop, or to `/Library/Management/Logs` when the app is running as root. Reports include the timestamp, computer name, user/device details when available, FileVault state, failed policy details, and diagnostics.

Contact IT uses `branding.helpContactInfo` (an email address, an https URL, or plain text). There is no hardcoded placeholder address.

## Package

The package script builds the app and creates an unsigned installer under `dist/`.

```bash
./build_package.sh
```

## Notes

- Review setup workflows before production use, especially local account creation, policy execution, and support contact behavior. Identity-provider passwords are not stored.
- Keep organization-specific domains, logos, policies, and support contacts in configuration rather than hard-coding them into the app.
- Validate a production config with `--validate-config` and resolve any errors (and treat warnings such as `debugMode` or an admin `accountType`) before deploying it.
- Set `bannerImage` in configuration to use your own banner instead of the built-in default artwork.
- Build output under `build/` and package output under `dist/` should stay out of source control.

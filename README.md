# GymLog

GymLog is an iOS workout tracker built with SwiftUI. Log the muscle groups and cardio you work on each day, then review your activity by week.

## Open the Web App

Open the live GymLog website in Safari or another browser: [https://codingvala.github.io/GymLog/](https://codingvala.github.io/GymLog/). The website loads workouts from the public `codingvala/gymlog-data` repository. Website edits are saved only in that browser and do not sync back to GitHub or the iOS app.

## Features

- Daily checklist for chest, shoulders, biceps, triceps, back, legs, abs, and cardio
- Browse days by week and revisit previous workout logs
- View future dates without editing or logging workouts
- Weekly workout summary
- Light and dark appearance
- Local on-device storage with SwiftData; no account or network connection required

## Requirements

- macOS with Xcode
- iOS 17 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Build

From this directory, generate the Xcode project and open it:

```sh
xcodegen generate
open GymLog.xcodeproj
```

In Xcode, select an iPhone simulator or connected device and run the **GymLog** scheme.

## Optional GitHub Sync

The app uploads a JSON backup (`workouts.json`) to the `codingvala/gymlog-data` GitHub repository. Local SwiftData remains the primary store; each save, delete, or clear operation is saved locally first and then synced when GitHub sync is configured. If a sync fails, local data is kept and can be retried from GitHub Sync settings.

The static website can load the workout backup only when the data repository is public. Making it public exposes the full repository and its commit history to everyone. Website changes are stored locally in the browser; app changes continue syncing to GitHub from the iOS app.

Open the gear icon in the app, enter the GitHub account/organization and repository name, and enter a fine-grained personal access token. Limit the token to that repository and grant **Contents: Read and write**. The app stores the token in the iOS Keychain; do not put it in source code or share it. The token is still available to the app on this device, so revoke it in GitHub if the device or token is lost.

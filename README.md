# GymLog

GymLog is an iOS workout tracker built with SwiftUI. Log the muscle groups and cardio you work on each day, then review your activity by week.

## Open the Web App

Open the live GymLog website in Safari or another browser: [https://codingvala.github.io/GymLog/](https://codingvala.github.io/GymLog/). Workout data saved on the website stays in that browser and does not sync with the iOS app.

## Features

- Daily checklist for chest, shoulders, biceps, triceps, back, legs, abs, and cardio
- Browse days by week and revisit previous workout logs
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

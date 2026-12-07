# SportReady Fitness

SportReady Fitness is an offline Android app built with Flutter and Dart. It helps athletes plan practices, time drills, and record injury notes.

## Features

- Create, edit, and delete training plans.
- Time drills and review completed sessions in Training History.
- Save an injury note against a specific drill in a completed session.
- View upcoming practices and training totals on the Dashboard.
- Browse demo doctor profiles by city and specialty.

## Offline storage

The app uses SQLite on the Android device to store accounts, training plans,
completed sessions, and injury notes. The Dart API was tested separately.
The Flutter app runs with the API server stopped.

## Run the app

Open the project in Android Studio and select an Android emulator or device.
From the project folder, run:

```powershell
flutter pub get
flutter run
```
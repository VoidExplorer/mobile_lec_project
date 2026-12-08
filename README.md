# Smart Habit Tracker

A Flutter app for creating healthy routines and tracking whether each habit is done. Habits are stored locally, so the tracker works without an account.

## Team

| Member | Student ID |
|---|---:|
| Youssef Mohamed Hassan | 2305382 |
| Fares Osama Khalifa | 2305418 |
| Mohamed Ahmed Mohamed | 2305365 |
| Wael Ayman Yousry | 2305360 |
| Adham Mahmoud Mahmoud | 2305367 |

## Features

- **Manage habits:** add, edit, and delete habits. The form rejects empty names and names containing only spaces.
- **Track completion:** mark a habit Done or Not Done. Its status is saved locally.
- **Search and filter:** search habit names and filter the list to show all, completed, or not-done habits. Search and status filters can be combined.
- **Statistics:** see completed, remaining, and total habits, a completion percentage, and a doughnut chart. The percentage is calculated as `completed habits / total habits × 100`. With no habits, the app shows an empty state instead of dividing by zero.
- **Theme preference:** switch between light and dark themes. The selection is saved on the device with SharedPreferences.
- **REST API quote:** Home fetches a random quote and its author from [DummyJSON](https://dummyjson.com/docs/quotes). Use **New quote** to request another one.
- **Local JSON tips:** Home reads habit tips from `assets/data/habit_tips.json` and converts them to `HabitTip` Dart objects.
- **Navigation:** move between Habits, Home, and Statistics using the bottom navigation bar.

## Tech stack

- Flutter and Dart
- SQLite for local habit data (`sqflite`)
- `sqflite_common_ffi_web` for SQLite on Flutter Web; browser data is persisted in IndexedDB
- `shared_preferences` for the theme setting
- `http` for the quote API request
- `fl_chart` for the Statistics doughnut chart

## Run the app

### Requirements

- Flutter SDK installed and available in `PATH`
- Android Studio and Android SDK to run on an Android emulator or device
- A working internet connection for the REST API quote. Habit storage and local JSON tips do not require internet.

### Run on Chrome

From the project root (the folder containing `pubspec.yaml`):

```powershell
flutter pub get
dart run sqflite_common_ffi_web:setup
flutter run -d chrome
```

The web setup command prepares the SQLite WebAssembly and worker files under `web/`. If you change the development server port, the browser treats that origin as separate web storage; use the same localhost address and port to see the same browser database.

### Run on Android

Make sure an Android device or emulator is available, then run from the project root:

```powershell
flutter pub get
flutter doctor
flutter run
```

## How the app is organized

```text
lib/
  db/          SQLite access and platform-specific database setup
  models/      Habit, quote, and habit-tip data models
  pages/       Habits, Home, navigation, and Statistics screens
  services/    REST quote requests and local JSON loading
assets/data/
  habit_tips.json
web/
  sqlite3.wasm and sqflite_sw.js for SQLite on the web
```

### Data flow

1. The Habits screen reads habit rows from SQLite and displays them in a `ListView`.
2. Add, edit, delete, and completion actions write changes to SQLite, then reload the list.
3. Statistics reads the same rows and calculates the counts and percentage from their saved completion state.
4. The Home screen makes a separate HTTP request for a quote and loads habit tips from the bundled JSON asset.

## Submission files

Add the final course deliverables at these paths before submitting:

| Deliverable | File path |
|---|---|
| PDF report | `docs/report.pdf` |
| PowerPoint presentation | `docs/presentation.pptx` |
| Short demo video | `media/demo.mp4` |

After adding each file, replace the path text above with a clickable relative link if desired. Keep source code in this repository and include screenshots of the running app with the submission.

## Repository

[VoidExplorer/mobile_lec_project](https://github.com/VoidExplorer/mobile_lec_project)

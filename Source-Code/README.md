# TripDesk — Flutter Rainwater / Trip Expense Calculator

The Flutter application lives in this `Source-Code/` folder. All `flutter` commands
run from this folder:

```powershell
cd Source-Code
flutter pub get
flutter run -d <android-device-id>
flutter build apk --release
```

## App purpose

TripDesk is an offline-first trip and expense tracker. Users create trips (name,
origin, destination, start date, distance) and log expenses (category, amount,
date, note) against a trip. Data persists locally on the device using
`shared_preferences` (JSON), so no network connection or account is required.
The app shows per-trip totals, category breakdowns, cost per kilometre, a
history list, and a sharing option.

## Features

- Create, read, update, delete trips
- Create, edit, delete expenses per trip (with undo delete)
- Expense categories: toll, fuel, parking, other
- Per-trip expense totals, category totals, highest expense, cost per km
- Trip history with filtering and summary
- Export/share trip data via Android share sheet
- Offline local storage (SharedPreferences) with corrupt-data preservation and
  storage-scheme migration
- Light/dark/system theme
- Professional launcher icon (TripDesk) generated from `assets/icon/tripdesk_icon.png`

## Architecture

- `lib/main.dart` — entry point; provides `TripProvider` via `provider`
- `lib/app.dart` — `MaterialApp`, routes, startup gate (loads saved data)
- `lib/models/` — `Trip`, `Expense`, `calculation` (immutable models with
  `toJson`/`fromJson` and `copyWith`)
- `lib/providers/trip_provider.dart` — `ChangeNotifier` managing trips/expenses,
  CRUD, persistence, totals, and summaries
- `lib/services/storage_service.dart` — offline storage over `shared_preferences`
  with validation, corrupt-data backup, and scheme migration
- `lib/services/history_service.dart` — rain-calculation history storage
- `lib/screens/` — UI screens (home, calculate, history, guide)
- `lib/widgets/` — reusable widgets
- `lib/theme/` — app theme
- `android/` — Android project (Gradle Kotlin DSL)

## Offline storage

Trip and expense data are serialized to JSON and stored in Android
`SharedPreferences` under keys `tripdesk_trips_json` and
`tripdesk_expenses_json`. A storage scheme version (`tripdesk_storage_scheme_version`)
tracks migrations. Corrupt raw values are preserved under backup keys rather than
silently discarded. Data is device-local only; uninstalling the app clears
`SharedPreferences` and erases local data unless backed up separately.

## Folder structure (Source-Code/)

```
Source-Code/
├── android/              # Android project (Gradle Kotlin DSL)
│   └── app/
│       ├── build.gradle.kts   # signing config reads local.properties (never committed)
│       └── src/main/
│           ├── AndroidManifest.xml   # label="TripDesk", icon=@mipmap/ic_launcher
│           └── res/
│               └── mipmap-*/ic_launcher.png
├── assets/
│   └── icon/
│       └── tripdesk_icon.png   # 1024x1024 launcher icon source
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── core/
│   ├── models/       # Trip, Expense, calculation
│   ├── providers/    # TripProvider
│   ├── routes/
│   ├── screens/
│   ├── services/     # storage_service, history_service
│   ├── theme/
│   └── utils/
├── test/             # unit / widget tests
├── integration_test/ # integration tests
├── pubspec.yaml      # dependencies, version 1.0.0+1, flutter_icons config
├── analysis_options.yaml
└── README.md
```

## Setup

1. Install the Flutter SDK (stable channel) and accept Android licenses:
   ```powershell
   flutter doctor
   flutter doctor --android-licenses
   ```
2. From `Source-Code/`, fetch dependencies:
   ```powershell
   flutter pub get
   ```
3. (Optional) Regenerate launcher icons from the source asset:
   ```powershell
   flutter pub run flutter_launcher_icons:main
   ```
4. Run on a device/emulator:
   ```powershell
   flutter run -d <device-id>
   ```

## Analysis, formatting, and tests

```powershell
flutter analyze
dart format lib/ test/ integration_test/
flutter test
flutter test integration_test/
```

## APK build steps

### Debug APK (early testing only — NOT a release)

From the project root (`Source-Code/`):

```powershell
flutter build apk --debug
```

Output:
```
build/app/outputs/flutter-apk/app-debug.apk
```

Install on a phone (USB debugging enabled, device authorized):

```powershell
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Without adb, copy the APK to the phone, enable "Install unknown apps" for the
file manager/browser used to transfer it, then open the APK.

### Release APK (distributable)

From `Source-Code/`:

```powershell
flutter build apk --release
```

Expected output:
```
build/app/outputs/flutter-apk/app-release.apk
```

## Release signing (read before distributing)

Android requires every APK to be signed. A release APK must be signed with your
own release key; a debug APK is signed with the SDK debug key and must not be
distributed as a release.

### Create a release keystore (run once, keep it safe)

Use `keytool` (bundled with the JDK). Example:

```powershell
keytool -genkey -v -keystore tripdesk-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias tripdesk
```

You will be prompted for:
- Keystore password
- Key password (can be the same)
- Distinguished name (CN, OU, etc.) — can be left at defaults for personal use

### Configure signing without committing secrets

1. Back up `tripdesk-release.jks` to at least one offline location (e.g. an
   encrypted external drive or a password manager). Losing this file means you
   can never update the app on the Play Store under the same package ID.
2. Create `Source-Code/android/local.properties` (this file is gitignored and
   must never be committed):

   ```
   keyStore=C:/path/to/tripdesk-release.jks
   keyStorePassword=your-keystore-password
   keyAlias=tripdesk
   keyPassword=your-key-password
   ```

   Use absolute paths. Forward slashes work on Windows.
3. Build the release APK. `android/app/build.gradle.kts` reads `local.properties`;
   if it is missing or incomplete, the build falls back to debug keys and the
   output is **test-signed** — do not distribute it as a production release.

### Never commit

Never add `*.jks`, `*.keystore`, `*.keys`, `local.properties`, or any file
containing passwords/signing secrets to version control. They are covered by
`.gitignore`.

If you lose the release key:
- You cannot publish an update to the existing app on the Play Store.
- You must release under a new package ID, and existing users will not receive
  updates (the old app remains installed).

### Application ID (do not change after release)

`applicationId = "com.kaniha.tripdesk"` (android/app/build.gradle.kts). Changing
it after release makes the Play Store treat the app as a different product:
existing users get no updates, app data is not shared or migrated, the old
package can remain installed alongside the new one, and per-package services
(e.g. Firebase/Cloud Messaging) break.

## Installing and testing the release APK

1. Build: `flutter build apk --release`
2. Copy `build/app/outputs/flutter-apk/app-release.apk` to the phone (USB cable,
   file manager, Bluetooth, or cloud storage).
3. On the phone, open Settings → Apps → Special app access → Install unknown apps
   → choose the app used to transfer the file (e.g. Files, Chrome) → allow
   installs from that source.
4. Open the APK and tap Install.
5. Launch the app and test: create a trip, add expenses, close and reopen the
   app (data should persist), edit and delete a trip/expense, check filters and
   summary, and use the share action.

**Warning:** Uninstalling an app erases its local data (`SharedPreferences`).
Do not uninstall an existing installation if preserving local data matters.

**Key mismatch:** An APK signed with a different key than an installed version
cannot update it — you must uninstall the old app first (which erases its local
data).

## Versioning

`pubspec.yaml`: `version: 1.0.0+1`
- `versionName` = `1.0.0`
- `versionCode` = `1`

Bump `versionName` for user-facing releases and `versionCode` (integer) for every
upload to the Play Store.

## Troubleshooting

- `flutter` not recognized: install the Flutter SDK and add its `bin` directory
  to PATH, then run `flutter doctor`.
- Release build fails with signing errors: verify `local.properties` exists,
  paths/passwords are correct, and the `.jks` file is at the configured path.
- Build falls back to debug keys / output labeled test-signed: `local.properties`
  is missing or incomplete; create it per the instructions above.
- `adb install` fails with `INSTALL_FAILED_UPDATE_INCOMPATIBLE`: the installed
  app was signed with a different key; uninstall it first (data will be erased).

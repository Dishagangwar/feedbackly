# Feedbackly

A Flutter app that lets a device owner collect structured bug reports from other
people on the owner's device, and export them securely as CSV.

| Login | User details | Bug description |
|---|---|---|
| ![Login](docs/screenshots/1_login.png) | ![User details](docs/screenshots/2_user_details.png) | ![Bug description](docs/screenshots/3_bug.png) |
| **Media** | **Thank you** | **Owner export** |
| ![Media](docs/screenshots/4_media.png) | ![Thank you](docs/screenshots/5_thank_you.png) | ![Export](docs/screenshots/6_export.png) |

Screenshots use sample data from the device test.

Design choices, challenges and improvements: [docs/DESIGN.md](docs/DESIGN.md).

## Features

- Google Sign-In with Firebase Authentication, bound to one owner per install
- Five-screen flow that returns to an empty form after each submission
- BLoC (`flutter_bloc`) for state, `get_it` for dependency injection
- Encrypted SQLite database (`sqflite_sqlcipher`) behind a single service layer
- Media and CSV saved to `Download/Feedbackly/` through Android MediaStore
- Export and sign-out require fingerprint, face, PIN, pattern or password

## Setup

Requirements: Flutter 3.47 (Dart 3.13), JDK 17, an Android device or emulator
with Google Play services (Android 7.0 / API 24 or newer).

### 1. Firebase

The Firebase config file is not committed; use your own project.

1. Create a project at <https://console.firebase.google.com>.
2. Add an **Android app** with package name `com.dishagangwar.feedbackly`.
3. Add your debug **SHA-1** fingerprint (and release SHA-1 for release builds):

   ```sh
   keytool -list -v -keystore ~/.android/debug.keystore \
     -alias androiddebugkey -storepass android
   ```

4. In **Authentication > Sign-in method**, enable **Google**.
5. Download `google-services.json` **after** the two steps above and place it in
   `android/app/`.

Without the file the app still builds, and the login screen says what is missing.

### 2. Run

```sh
flutter pub get
flutter run
```

On an emulator, add a Google account and set a screen lock (needed for export).

## Using the app

1. The owner signs in. The first account used becomes the owner of this install.
2. Hand over the device: details, description, media, submit.
3. To export, tap the shield icon on the first screen, then **Export CSV**.

Output:

```
Download/Feedbackly/Media/fb_<id>_<n>.<ext>
Download/Feedbackly/Exports/feedback_<yyyyMMdd_HHmmss>.csv
```

CSV columns: `Device Owner`, `User Details`, `Bug/Issue`, `User Device`,
`Description and Media Links`.

To move the install to a different owner, clear the app's data. This also
deletes the stored feedback, so export first.

## Tests

```sh
flutter analyze
flutter test                                # unit, bloc and widget tests
flutter test integration_test -d <device>   # real database, MediaStore, export
```

The device test fakes Google Sign-In, the system picker and (by default) the
biometric prompt. Add `--dart-define=REAL_BIOMETRICS=true` to use the real
prompt and enter the device PIN when asked. It leaves sample files in
`Download/Feedbackly/`.

## Release build

Create `android/key.properties` (ignored by git):

```properties
storeFile=/absolute/path/to/upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

Then `flutter build appbundle`. Without this file, release builds are signed with
the debug key and must not be distributed.

## Project layout

```
lib/
  app/        theme, transitions, root widget
  blocs/      auth, feedback_form, owner, redirect
  core/       DI, validators, CSV encoding, logging
  data/       models, database service, encrypted opener
  services/   auth, biometrics, media store, picker, repository, export
  ui/         screens and widgets
android/app/src/main/kotlin/   MediaStore platform channel
```

## Platform support

Android is the target and the tested platform. iOS has usage descriptions and a
Documents-folder fallback for storage, but has not been built or tested, and
still needs `GoogleService-Info.plist` plus the Google URL scheme.

# Feedbackly: design choices, challenges and improvements

## The problem shape

One person owns the device. Many other people type personal details into it. So
the app has two trust levels, and a submitter must not be able to read earlier
entries, export them or sign the owner out.

## Architecture

```
UI (screens)  --events-->  BLoCs  -->  Repository / services  -->  SQLCipher
              <--states--                                     -->  MediaStore
```

- **BLoC per concern:** `AuthBloc` (who may use the app), `FeedbackFormBloc`
  (one draft across three screens), `OwnerBloc` (privileged actions),
  `RedirectBloc` (thank-you countdown).
- **Interfaces at every platform boundary** (auth, biometrics, storage, picker,
  device info), registered in `get_it`. Tests swap them for fakes.
- **One database service** owns all SQL. Tables: `owners`, `submitters`,
  `feedback`, `media`, with foreign keys and indexes.

## UI

The aim was an app that feels friendly to someone who has just been handed the
device, in the style of current mobile onboarding flows.

- **Login:** a dark canvas with slow colour glows and floating sample cards that
  show what the app collects before anyone signs in.
- **A colour per step:** violet (you), coral (the issue), teal (proof). The
  header gradient, focus rings, chips and button follow it, and step pills show
  progress.
- **Choices, not typing:** category is a grid of icon tiles and severity is a
  green-to-red scale.
- **Motion:** staggered entrances, slide-and-fade transitions, a header that
  collapses on scroll, a drawn success tick, confetti and a countdown ring.
- **Restraint:** decorative loops stop after a few seconds to save battery, and
  all of it stays still when the system asks to reduce motion.

Typeface: Plus Jakarta Sans (SIL Open Font License, bundled, so nothing is
fetched at run time). Owner controls live in a bottom sheet so the flow stays at
the five required screens.

## Security and privacy

| Risk | Measure |
|---|---|
| Someone else signs in | Install is bound to the first account; others are signed out at once. Signing out keeps the binding. |
| Submitter exports data or signs out | Both need a fresh biometric or device credential check. Any error means refusal. |
| Submitter sees the previous entry | The draft is replaced after each submission; saved entries are never shown. |
| Database copied off the device | SQLCipher, with a random 256-bit key held through the Android Keystore. |
| Data leaves through backups | Cloud backup and device transfer are disabled. |
| Spreadsheet formula injection | Cells starting with `= + - @`, tab or CR are prefixed with `'`. |
| Path abuse in the native channel | Generated file names, validated folder names, only app-owned source files. |
| Leftover plaintext | The temporary CSV and cached media copies are deleted. |
| Screen capture | Release builds set `FLAG_SECURE`. |
| Over-permissioning | System photo picker and camera app; storage permission only on Android 9 and below. |

**Known limits.** The assignment requires media and CSV in the Downloads folder,
so those files are plaintext and visible to anyone using the unlocked device.
The owner lock is enforced on the device only; a rooted device can bypass it.

## Reliability and scale

- A submission is all or nothing: files are copied first, rows are written in one
  transaction, and any failure removes the copied files.
- The draft ID is the primary key and submit events are dropped while one is in
  progress, so double taps cannot create duplicates.
- Export reads with keyset pagination and streams to a file, so memory does not
  grow with the number of entries.
- Files are copied natively on a background thread. Limits: 5 files, 50 MB each.
- Lost camera results are recovered if Android kills the activity.
- The schema is versioned for migrations.

## Delivery

GitHub Actions checks formatting, analysis and tests and builds an APK, with a
locked dependency set. Signing keys and Firebase config stay out of the
repository. The app builds without them, so CI needs no secrets.

## Challenges

- **Downloads under scoped storage.** I wrote a small Kotlin channel over
  MediaStore, using `IS_PENDING` so half-written files stay hidden, with a
  separate permission-based path for Android 9 and below.
- **Two storage systems, one submission.** The file system cannot join a database
  transaction, so the repository cleans up copied files itself on failure.
- **Secure storage defaults.** `flutter_secure_storage` erases its contents on a
  decryption error by default. That would orphan the encrypted database and free
  the owner binding, so it is turned off.
- **Replacing the owner row.** `INSERT OR REPLACE` deletes the row first, which
  breaks foreign keys from existing feedback. The service updates, then inserts.
- **Google Sign-In configuration.** On Android a missing SHA-1 can surface as
  "cancelled", which looks like the user closing the dialog.
- **Plugin requirements.** The biometric prompt needs `FlutterFragmentActivity`
  and an AppCompat theme.

## With more time

1. Password-encrypted export, or upload to a backend instead of Downloads.
2. Backend sync with an offline queue, server-side owner rules and App Check.
3. A verified reset or ownership-transfer flow, and recovery if the Keystore key
   is lost.
4. A retention policy and a delete-entry action (with consent text for
   submitters) to meet data protection duties.
5. Kiosk / screen pinning mode while a submitter holds the device.
6. Keep drafts across process death; clear cached media from abandoned drafts.
7. Crashlytics behind the existing logger, with no personal data in logs.
8. Localisation, a full accessibility pass, golden tests and tested iOS support.
9. Video thumbnails and compression.

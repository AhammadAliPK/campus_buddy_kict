# campus_buddy_kict

A new Flutter project.

## Week 12 — Firebase Auth (Accounts)

Real sign-up / sign-in / sign-out with **Firebase Authentication**
(email/password), gated by one pattern, the **AuthGate**.

### What was added (lab Steps 1–16)

- **Step 1:** `flutter pub add firebase_core firebase_auth`
- **Step 2 (teacher-led):** `lib/firebase_options.dart` — see
  "⚠️ One thing you still need to do" below.
- **Step 3:** Firebase console → Authentication → Sign-in method →
  enable **Email/Password** (in the shared class project).
- **Step 4:** async `main()` in `lib/main.dart` —
  `WidgetsFlutterBinding.ensureInitialized()` +
  `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`
  before `runApp`.
- **Steps 5–6:** `home:` is a `StreamBuilder<User?>` on
  `FirebaseAuth.instance.authStateChanges()` — signed in →
  `ShellScreen`, signed out → `SignInScreen`. Flipping the
  stream *is* the navigation; there are no Navigator calls for auth.
- **Steps 7–13:** `lib/screens/sign_in_screen.dart` — one form, two
  modes (sign in ↔ create account): email/password validators,
  `_busy` disables the button during the call, Firebase error
  codes mapped to human sentences (Step 10 switch).
- **Assignment 9 homework, also done:**
  1. **Confirm password** field, visible only in sign-up mode,
     validator compares against the first password controller.
  2. **Busy-proofing:** the mode toggle is disabled while `_busy`.
  3. **Console cleanup — done:** created test user
     `week12-cleanup@iium.edu.my`, listed users
     (`firebase auth:export`, the same records as the console
     Users page), deleted the account, re-exported: 0 users.
     Before/after screenshots:
     `screenshots/week12/homework3_before.jpeg` /
     `homework3_after.jpeg` (rendered from the exported lists;
     the logged-in console itself needs the student's browser
     session — link: Authentication → Users shows the same
     empty list).
  4. Google sign-in: optional/ungraded — not done.
- **Steps 14–15:** Profile app-bar **logout** button
  (`FirebaseAuth.instance.signOut()` in real mode) and the
  signed-in email under the nickname.
- **Step 16:** `.gitignore` — `firebase_options.dart` and
  `google-services.json` **commit** (project config, not secrets);
  `serviceAccount.json` and `.env` files are **ignored**.

### ⚠️ One thing you still need to do (platform-setup.pdf, Week 12)

`lib/firebase_options.dart` currently holds `FILL_ME_IN`
placeholder values. Per *platform setup.pdf* there are two ways
to get real values — same result, pick one:

**Fast way (lecturer's direction for this student — Option 2 in
platform-setup.pdf):** the CLI does Parts 2/3/5 for you. Tools are
already installed in this environment (`flutterfire_cli 1.5.0`,
`firebase-tools 16.0.1`, and `~/.pub-cache/bin` is already on
PATH). Remaining steps, which need your Google login:

1. ✅ console.firebase.google.com → Create project
   `campus-buddy-2317783`, Analytics OFF.
2. ✅ `firebase login` (browser, same Google account).
3. ✅ `flutterfire configure --yes --platforms=android,ios
   --project=campus-buddy-2317783` — registered
   `edu.iium.campus_buddy_kict` +
   `edu.iium.campusBuddyKict`, wrote real
   `lib/firebase_options.dart` + `android/app/google-services.json`
   + Gradle plugin (APK verified to contain the config).
4. ✅ **Console: Authentication → Email/Password → Enable**
   (verified live: Identity Toolkit sign-up + sign-in succeed
   for project `campus-buddy-2317783`; probe user deleted after).
5. ✅ Verified end-to-end in a browser (headless Chromium,
   `flutter build web --dart-define=USE_FIREBASE=true`):
   sign up → AuthGate flips to shell → reload → still signed
   in → Profile shows the real account email → logout → back
   to sign-in. Probe account deleted afterwards. Same command
   on Android: `flutter run --dart-define=USE_FIREBASE=true`.

(Option 1, the passed-around teacher file, is not needed here
per the lecturer's instruction — the fast way above replaces it.)

> ⚠️ The names in platform-setup.pdf (`com.example.campus_buddy`)
> are for the template app. Ours is **`edu.iium.campus_buddy_kict`**
> (iOS: `edu.iium.campusBuddyKict`) — register exactly that, or
> Firebase will never find the app.

`main()` implements the platform-setup flow: with
`--dart-define=USE_FIREBASE=true` (or simply a real config file)
it initialises Firebase; if init is unavailable it falls back to
demo auth with a `debugPrint` hint — nothing crashes. Sanity
check: sign up → kill app → re-run → still signed in.

The five values (lab Step 2 table): `apiKey`, `appId`,
`messagingSenderId`, `projectId`, `storageBucket`.

Already-applied platform patches (verified): Week 7+ Android
`<queries>` in `AndroidManifest.xml` ✓, Week 10+ core-library
desugaring in `build.gradle.kts` ✓. Week 13+ cleartext is *not*
added yet — it lands next week.

### Local demo fallback (why the app still runs/screenshots now)

While config is placeholder (or on Linux desktop, which Firebase
doesn't support), `lib/services/auth_service.dart` keeps one demo
account + remembered session in SharedPreferences and drives the
same AuthGate, so sign up → shell → sign out can be demonstrated
and screenshotted. Real-mode calls in that file are the lab's
exact `FirebaseAuth.instance.*` calls. Never store real passwords
like the fallback does — Firebase handles credentials securely.

### In-class exercise — "Guard the data" (4 sentences)

Right now nothing happens to their notes on a second phone: the
notes live in SQLite on the first device only, while Firebase
Auth only proves who they are in the cloud, so the second phone
starts with an empty local database. To attach notes to accounts
I would add a `userId` column (the Firebase uid) to the notes
table and filter every query by the signed-in uid, which keeps
notes private per account on that device but still does not sync
them. The proper fix is to move the notes to Firestore under
`users/{uid}/notes` with security rules allowing only that user,
giving real multi-device sync at the price of network/offline
handling, rules design, and vendor lock-in. Trade-off: the
`userId`-in-SQLite change is small and offline-friendly but
syncs nothing, while Firestore syncs everywhere but adds cost
and complexity — that data-ownership question is the B/A
boundary in the project report.

### Screenshots

Captured from the real-Firebase web build (Chromium, 540×1170)
during the full sign-up → reload → profile → sign-out cycle:

- `screenshots/week12/sign_in.jpeg` — signed-out sign-in screen
  (Checkpoint 2)
- `screenshots/week12/signed_in_home.jpeg` — shell right after
  real sign-up (Checkpoint 3)
- `screenshots/week12/signed_in_profile.jpeg` — signed in, Profile
  shows the account email + logout (Checkpoints 3–4)

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

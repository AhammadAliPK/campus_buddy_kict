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
desugaring in `build.gradle.kts` ✓. Week 13 cleartext
(`android:usesCleartextTraffic="true"`, dev only) added with
the Week 13 backend — see below.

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

## Week 13 — Your Own Backend (Campus News API)

The app talks back: a small server of our own holds the news in a
database file, and the Flutter app reads/writes it over HTTP.
Three tiers: **Flutter (client) ■ json-server (API) ■ db.json
(database)**. The app never opens `db.json` — the server is the
only program that touches it; HTTP is the doorway (the outline's
"database connectivity", §13.4). Contrast Week 11: there the DB
lived inside the app and nobody else could share it.

### What was added (lab Steps 1–18)

- **Steps 1–3:** `../campus-api/` sits **beside** this project
  (not inside it), holding `db.json` — the two lab starter items
  plus two of ours (id 3 Dar al-Hikmah Library extended hours,
  id 4 Inter-Kulliyyah futsal friendly) — and a `package.json`
  pinning `json-server@0.17.4` (v1 beta turns ids into strings;
  pinning matches `fromJson`). Run with
  `npx json-server@0.17.4 db.json --port 3000 --host 0.0.0.0`
  (`--host 0.0.0.0` = every interface, so emulator/phone/browser
  all reach it). `GET /news`, `GET /news/1`,
  `GET /news?title_like=bus` all verified — **Checkpoint 1**
  screenshot: `screenshots/week13/browser_news.jpeg`.
- **Steps 4–5:** `curl -X POST /news` → the server assigned
  `id: 5`, answered 201, and wrote the item into `db.json` and
  every later `GET`. `curl -X DELETE /news/5` removed it again
  (response, browser, file all agreed) — **Checkpoint 2**:
  `screenshots/week13/browser_after_curl_post.jpeg`.
- **Step 6:** `lib/models/news_item.dart` (defensive
  `fromJson`: `int.tryParse('${json['id']}')`, `?? ''`/`?? 'Admin'`
  fallbacks) and `lib/services/news_service.dart` with `list()`
  (GET) and `add()` (POST, `Content-Type: application/json`,
  expects 201).
- **Step 7:** `NewsService._pickBaseUrl()` — `--dart-define=API_URL`
  wins; Chrome/iOS-simulator/desktop → `http://localhost:3000`;
  Android emulator → `http://10.0.2.2:3000` (10.0.2.2 exists
  ONLY inside the emulator; using it elsewhere = forever-spinner).
- **Step 8:** `android:usesCleartextTraffic="true"` in
  `AndroidManifest.xml` (dev only — verified present in the
  built APK's manifest via `aapt2 dump xmltree`).
- **Steps 9–15:** `lib/screens/news_screen.dart` — the Week 8
  FutureBuilder triangle (loading / "API unreachable" + Retry /
  list of Cards), `_reload()` with a block body (setState must
  return void), and `NewsComposerDialog` (Week 5 form: validators,
  busy flag, pops `true` on success).
- **Step 16:** FAB **Post** on the news screen + a **Campus news**
  card on Home. **Checkpoint 3** verified end-to-end in a browser
  (real Firebase sign-in → list loads from our server → post from
  the composer → item appears in the list, in `GET /news`, and in
  `db.json`): `news_list.jpeg`, `news_composer.jpeg`,
  `news_posted.jpeg` in `screenshots/week13/`.
- **Step 17 / Checkpoint 4:** verified with a *second HTTP
  client* (curl as "Student B": POST → 201, item visible in the
  same `GET /news`, then deleted, count back to 4). The literal
  paired-laptops run still needs a classmate on the same Wi-Fi —
  see "Run it cold" below; nothing about the app changes, only
  `--dart-define=API_URL=http://<A's LAN IP>:3000`.
- **Step 18:** committed. `campus-api/` lives **outside** this
  git repo (sibling folder, per the lab), so `node_modules/` is
  never committed with the app; recreate the backend from the
  instructions below (full `db.json` included).

### Bonus round (Steps 19–22) — day filter on My Courses

Already present in this codebase from earlier weeks in a stronger
form (`ChoiceChip` row + `_selectedDay` + `_visibleCourses`), so
no rewrite was needed: null = All, tapping **Tuesday** shrinks
the list to Tuesday's course, the summary card still counts
everything, mutations resolve by course **code** (not filtered
index — the lab's `realIndex` problem cannot occur), swipe-UNDO
restores in place, and the empty-day guard now reads the lab's
words: *"Nothing here — try another day"* (Step 22). Pinned by a
widget test; screenshot: `courses_day_filter.jpeg` (Tuesday
selected, only CSCI 4321 listed, summary still "3 courses").

### In-class exercise — comments contract (verified with curl)

Contract designed first, then proven against json-server.
`db.json` gained a `comments` collection; every comment carries
the `newsId` of its news item (the tie-in):

| Method | Path | Request | Response | Codes |
|---|---|---|---|---|
| GET | `/news/:id/comments` | — | `[{id, newsId, author, body, createdAt}]` | 200 |
| POST | `/news/:id/comments` | `{author, body, createdAt}` JSON (`newsId` comes from the path) | the created comment `{id, newsId, author, body, createdAt}` | 201 |
| GET | `/comments?newsId=:id` | — (equivalent query form) | same array as the nested GET | 200 |

What worked: nested GET, `?newsId=` query, and nested POST all
serve real data (sample comments seeded; test posts cleaned up).
What surprised us:

1. `GET /news/99/comments` (no such news) returns `[]` with
   **200**, not 404 — json-server never checks the parent exists.
   A real API would 404; the contract above promises 200 here
   only because that is what the mock actually does.
2. Nested POST stores `newsId` as a **string** (`"2"`, copied from
   the URL), while `POST /comments` with a numeric `newsId`
   stores a number. Reads still match both, but the stored types
   differ — exactly why `NewsItem.fromJson` parses ids with
   `int.tryParse` instead of casting.
3. The lab's safe ritual matters: hand edits to `db.json` were
   made with the server stopped, then restarted. Also note
   json-server pretty-rewrites the whole file on every write.

### Homework (Assignment 10)

1. **Delete from the app — done:** long-press a news item →
   confirm dialog → `NewsService.delete(id)` (`http.delete` on
   `/news/$id`) → reload; failures show a SnackBar like every
   other mutation. Verified in the browser: the app-posted item
   was long-pressed, confirmed, and the server count went
   5 → 4 (`news_delete_dialog.jpeg`, `news_after_delete.jpeg`).
2. **Pull-to-refresh + empty state — done:** the list is a
   `RefreshIndicator` over an `AlwaysScrollableScrollPhysics`
   ListView; an empty server shows a friendly "No news yet —
   pull to refresh, or tap Post…" state (still pullable).
3. **This README section** (below) — how to run everything cold.

### Run it cold (marker instructions)

Two terminals. Terminal 1 is the backend; Terminal 2 is the app.
The backend folder sits **next to** this Flutter project:

```
your-projects/
  campus_buddy_kict/   ← this repo (the app)
  campus-api/          ← the server (recreate if missing, below)
```

**Terminal 1 — start the backend:**

```bash
cd ../campus-api            # beside campus_buddy_kict/
npm install                 # first time only (pins json-server 0.17.4)
npm start                   # = npx json-server@0.17.4 db.json --port 3000 --host 0.0.0.0
```

Leave it running. Sanity check in a browser:
`http://localhost:3000/news` should list the news as JSON.

If `campus-api/` doesn't exist on your machine, recreate it:
`mkdir campus-api`, `npm init -y`, `npm i -D json-server@0.17.4`,
add `"start": "json-server db.json --port 3000 --host 0.0.0.0"` to
its `package.json` scripts, and create this exact `db.json`
(4 news items + the exercise comments):

```json
{
  "news": [
    {"id": 1, "title": "Career Fair @ KICT", "body": "Bring your CV — 40 companies, 10am–4pm, LT Atrium.", "author": "KICT Admin", "createdAt": "2026-10-12T09:00:00Z"},
    {"id": 2, "title": "Mid-term break bus schedule", "body": "Extra buses to Gombak every 30 minutes.", "author": "STADD", "createdAt": "2026-10-13T08:30:00Z"},
    {"id": 3, "title": "Dar al-Hikmah Library extended hours", "body": "Library stays open until midnight during exam week — group study rooms bookable online.", "author": "IIUM Library", "createdAt": "2026-10-14T09:00:00Z"},
    {"id": 4, "title": "Inter-Kulliyyah futsal friendly", "body": "KICT vs Engineering friendly match this Saturday, 5pm at the Sports Complex. Come support the team.", "author": "KICTSA", "createdAt": "2026-10-15T08:30:00Z"}
  ],
  "comments": [
    {"id": 1, "newsId": 1, "author": "Aina (KICT)", "body": "40 companies — bringing my CV, thanks for the heads-up!", "createdAt": "2026-10-12T10:15:00Z"},
    {"id": 2, "newsId": 1, "author": "Farhan (KICT)", "body": "Is there a lineup for the resume clinic?", "createdAt": "2026-10-12T11:02:00Z"},
    {"id": 3, "newsId": 2, "author": "STADD reply", "body": "Buses run from the main gate, every 30 minutes until 10pm.", "createdAt": "2026-10-13T09:20:00Z"}
  ]
}
```

**Terminal 2 — run the app** (from inside `campus_buddy_kict/`).
The right server address is picked automatically per target;
sign in first (Week 12 AuthGate), then Home → **Campus news**:

| Where the app runs | Server address | Command |
|---|---|---|
| Chrome / iOS simulator / desktop | `http://localhost:3000` (auto) | `flutter run -d chrome` |
| Android emulator | `http://10.0.2.2:3000` (auto) | `flutter run` |
| Real phone (same Wi-Fi) | your PC's LAN IP (override) | `flutter run --dart-define=API_URL=http://192.168.x.x:3000` |
| Classmate's server (Checkpoint 4) | their LAN IP (override) | same, with their IP |

Find the LAN IP with `ipconfig` (Windows) / `ifconfig`
(macOS/Linux) — look for `192.168.x.x`. The server must be
started with `--host 0.0.0.0` (the `npm start` script already
does). Multiple `--dart-define`s combine freely, e.g. real
Firebase + a phone backend together:
`flutter run --dart-define=USE_FIREBASE=true --dart-define=API_URL=http://192.168.1.5:3000`.
(Plain `http://` works on Android thanks to the dev-only
cleartext flag; never ship that flag in a release build.)

### Screenshots (`screenshots/week13/`)

- `browser_news.jpeg` — Checkpoint 1: `GET /news` in a browser
- `browser_after_curl_post.jpeg` — Checkpoint 2: curl-posted item
- `comments_news1.jpeg` — exercise: `GET /comments?newsId=1`
- `news_list.jpeg` — Checkpoint 3: list loaded from our server
- `news_composer.jpeg` — composer filled (title/body/author)
- `news_posted.jpeg` — the app-posted item in the list
- `news_delete_dialog.jpeg` / `news_after_delete.jpeg` — Homework 1
- `courses_day_filter.jpeg` — bonus: Tuesday filter applied

### Verification notes

`flutter analyze` clean; `flutter test` 8/8 (model decoding,
day-filter behaviour added this week). The full cycle above was
verified in headless Chromium against the real json-server and
real Firebase auth (probe account created for the test, deleted
afterwards; test news/comments likewise cleaned up, `db.json`
back to the 4 + 3 starter records). The debug APK builds and its
manifest carries `usesCleartextTraffic=true`. No Android
device/AVD exists on the dev machine, so the Android-emulator
(10.0.2.2) and real-phone runs are the student's final check —
commands in the table above.

> Awareness (Postgres companion sheet): swapping `db.json` for
> PostgreSQL behind a FastAPI+psycopg server changes **nothing**
> in this app — same URLs, same JSON contract (`created_at AS
> "createdAt"`, `%s` placeholders, `RETURNING` for the 201).
> That interchangeability is the point of APIs; we implemented
> the lab's JSON Server route.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

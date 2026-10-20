# ReadMe — Smart Library Management for Personal Use

Flutter + Firebase implementation of the FYP proposal *"ReadMe: Smart Library
Management for Personal Use with Intelligent Duplicate Detection"*.

## Where everything is (maps to Chapter 3)

```
lib/
├── main.dart                     App entry point
├── app.dart                      Theme + AuthGate (Login vs Dashboard, Fig 3.2)
├── firebase_options.dart         PLACEHOLDER – replaced by `flutterfire configure`
│
├── core/                         constants (statuses, categories, 90% threshold), theme, helpers
├── models/                       ERD entities (Fig 3.5)
│   ├── user_profile.dart         User
│   ├── book.dart                 Book
│   ├── reading_record.dart       Reading Record
│   └── reading_goal.dart         Reading Goal
│
├── logic/                        APPLICATION LAYER (Fig 3.4)
│   ├── levenshtein.dart          Levenshtein Distance + Equation 3.1 similarity score
│   ├── duplicate_detector.dart   Algorithm 3.1 – Intelligent Duplicate Detection
│   ├── recommendation_engine.dart Algorithm 3.2 – Rule-Based Reading Recommendation
│   └── analytics_service.dart    Reading analytics, goal progress, achievements
│
├── services/                     DATA LAYER (Firebase)
│   ├── auth_service.dart         Firebase Authentication (register/login/logout/reset)
│   ├── library_repository.dart   Cloud Firestore reads/writes
│   └── app_scope.dart            Passes services to every screen
│
├── screens/                      PRESENTATION LAYER (UI mockups 1–11)
│   ├── splash_screen.dart        1. Splash
│   ├── auth/login_screen.dart    2. Login   (+ register_screen.dart)
│   ├── dashboard_screen.dart     3. Dashboard (overview, recommendations, recent activity)
│   ├── library_screen.dart       4. My Library (search + filters)
│   ├── book/book_form_screen.dart 5. Add Book  &  9. Edit Book  (runs duplicate check)
│   ├── analytics_screen.dart     6. Reading Analytics
│   ├── goals_screen.dart         7. Goals + achievements
│   ├── book/book_detail_screen.dart 8. Book Details (update status, rating, history)
│   ├── book/duplicate_warning_screen.dart 10. Duplicate Warning
│   ├── profile_screen.dart       11. Profile
│   └── home_shell.dart           Bottom navigation that links all tabs
└── widgets/common.dart           Reusable UI pieces (book tile, cover, charts)

test/                             Functional tests using the thesis examples
firestore.rules                   Firestore security rules (users only see their own data)
```

**How a book is added (Algorithm 3.1 in the code):**
`book_form_screen.dart` → `repo.getBooks()` (Firestore) → `DuplicateDetector.check()`
→ if duplicate, opens `duplicate_warning_screen.dart` → otherwise `repo.addBook()`.

---

## Step 1 – One-time setup

Open this folder in VS Code (**File → Open Folder**) and run in the terminal
(**Terminal → New Terminal**):

```
setup.bat
```

(or double-click `setup.bat` in File Explorer). It:
1. generates the `android/` folder (`flutter create .`) — your code is not overwritten,
2. adds `firebase_core`, `firebase_auth`, `cloud_firestore`,
3. runs the tests (`flutter test`), which should all pass.

Requires Flutter **3.35 or newer** (`flutter --version`). If older, run `flutter upgrade`.

## Step 2 – Create the Firebase project

1. Go to <https://console.firebase.google.com> → **Add project** → name it `readme-app`.
2. **Build → Authentication → Get started → Email/Password → Enable**.
3. **Build → Firestore Database → Create database** → choose a region
   (e.g. `asia-southeast1`) → start in **production mode**.
4. **Firestore → Rules** → paste the contents of `firestore.rules` → **Publish**.

## Step 3 – Connect Firebase to the app

Install the Firebase CLI once (needs Node.js): `npm install -g firebase-tools`
then, in this folder:

```
firebase login
dart pub global activate flutterfire_cli
flutterfire configure
```

Pick your `readme-app` project and tick **android**. This overwrites
`lib/firebase_options.dart` with your real keys.

> If `flutterfire` is "not recognized", add
> `%LOCALAPPDATA%\Pub\Cache\bin` to your Windows PATH and reopen the terminal.

## Step 4 – Run

- Start an emulator (Android Studio → Device Manager → ▶) or plug in your phone
  with USB debugging on.
- VS Code: press **F5** (uses `.vscode/launch.json`, "ReadMe (debug)"),
  or run `flutter run`.

## Testing (Section 3.6)

| Command | What it checks |
|---|---|
| `flutter test` | Levenshtein, Equation 3.1 (92.31% example), Table 3.3 decision rules, Figure 3.19 recommendation example, widget rendering |
| `flutter analyze` | Static code check |

Manual functional tests (Table 3.5): register → login → add *Atomic Habits /
James Clear* → add *atomic habit / JAMES CLEAR* again → the Potential Duplicate
warning appears.

## Security features (ISA)

- Passwords handled only by Firebase Authentication (salted scrypt hashes), never stored in Firestore.
- Password policy: minimum 8 characters, letters + numbers.
- Generic "Incorrect email or password" message to prevent user enumeration;
  password reset does not reveal whether an email is registered.
- Email verification on registration.
- Firestore rules: per-user isolation (`request.auth.uid == uid`), field validation,
  append-only reading history, deny-by-default.
- Input validation and length limits on every form (ISBN format, page numbers, text lengths).

## Troubleshooting

| Problem | Fix |
|---|---|
| Splash says "Firebase is not configured yet" | Do Step 3 |
| `minSdkVersion` error on build | In `android/app/build.gradle.kts` set `minSdk = 23` (or higher) |
| `PERMISSION_DENIED` from Firestore | Publish `firestore.rules` (Step 2.4) and make sure you are logged in |
| `initialValue` not defined (DropdownButtonFormField) | Run `flutter upgrade` (need 3.35+) |

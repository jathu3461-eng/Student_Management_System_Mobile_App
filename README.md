# Academic Student Companion (APP-01)

An Android-first **Flutter** mobile application backed by a reproducible **Node.js (Express)** local mock REST API for viewing enrolled courses, daily timetables, and attendance summaries with strict per-user data isolation and offline resilience.

---

## 1. Environment & Dependency Versions

| Component | Version |
| :--- | :--- |
| **Flutter SDK** | `3.47.5` (stable) |
| **Dart SDK** | `3.13.4` |
| **Node.js** | `v24.14.0` |
| **npm** | `11.9.0` |
| **Mobile Packages** | `http ^1.7.0`, `flutter_secure_storage ^11.2.0`, `shared_preferences ^2.5.6` |
| **Mock Server Packages** | `express ^4.21.2`, `cors ^2.8.5` |

---

## 2. Project Structure

```text
.
├── PRD.md                  # Full Product Requirements Document
├── TEST_EVIDENCE.md        # Acceptance criteria & test evidence log
├── docs/
│   ├── ARCHITECTURE_AND_CACHE_POLICY.md  # Navigation flow, layered architecture & cache policy
│   ├── API_FIXTURES.md                   # Seed data & documented 401/403/504/empty fixtures
│   └── FIXTURE_SERVICE_EVIDENCE.log      # Captured live HTTP + /debug/state E2E log
├── mock-server/            # Reproducible Node.js Express mock REST API
│   ├── src/
│   │   ├── fixtures.js     # Disjoint seed data for 2 students
│   │   ├── server.js       # Auth, ownership enforcement & /debug/* controls
│   │   └── index.js        # HTTP server entry point (port 3001)
│   └── test/api.test.js    # Automated Node.js API test suite
└── mobile_app/             # Flutter Android-first application
    ├── lib/
    │   ├── core/           # Config, date helpers, typed errors
    │   ├── models/         # User, Course, TimetableEntry, AttendanceSummary, CacheMetadata
    │   ├── data/           # TokenStore, LocalCacheStore, ApiClient, AcademicRepository
    │   ├── state/          # AppController (ChangeNotifier + session-epoch isolation)
    │   └── ui/             # Material 3 theme, reusable widgets, 5 screens + MainShell
    └── test/               # Unit, repository cache & widget/responsive tests
```

---

## 3. Sample Credentials & Seed Fixtures

Two students with **completely disjoint courses, timetables, and attendance**:

| Student | Email | Password | Courses (3 each) | Timetable (5 entries each) | Attendance |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Jathusagini** (`stu_001`) | `it24100076@gmail.com` | `200377800095` | `CS101`, `CS102`, `MA105` | 3 on **Today**, 2 on **Tomorrow**, 0 on **Today + 2** (empty day) | `CS101`: **8/10 (80%)**, `CS102`: 9/10 (90%), `MA105`: **0/0 (No sessions yet)** |
| **Thanusagini** (`stu_002`) | `it24100077@gmail.com` | `200377800096` | `BUS201`, `BUS202`, `EC204` | 3 on **Today**, 2 on **Tomorrow**, 0 on **Today + 2** (empty day) | `BUS201`: 6/8 (75%), `BUS202`: 10/10 (100%), `EC204`: 4/10 (40%) |

---

## 4. Quick Start & Setup Instructions

### Step 1: Start the Local Mock REST API
```powershell
cd mock-server
npm install
npm start
```
The server starts on `http://localhost:3001`.
- On an **Android Emulator**, the Flutter app connects automatically to `http://10.0.2.2:3001`.
- On a **physical Android device** connected via USB, run:
  ```powershell
  adb reverse tcp:3001 tcp:3001
  ```
  and launch Flutter with `--dart-define=API_BASE_URL=http://127.0.0.1:3001`.

### Step 2: Run the Flutter Mobile App
```powershell
cd mobile_app
flutter pub get
flutter run
```

### Step 3: Build a Reproducible Android APK
```powershell
cd mobile_app
flutter build apk --debug
# Output: mobile_app/build/app/outputs/flutter-apk/app-debug.apk
```
To install on a connected device/emulator:
```powershell
adb install -r mobile_app/build/app/outputs/flutter-apk/app-debug.apk
```

---

## 5. API Contract & Reproducible Failure Controls

### Core Endpoints
- `POST /login` — Authenticates fixture user; returns `{ token, user }` or `401`.
- `POST /logout` — Revokes active Bearer token.
- `GET /me/courses` — Returns authenticated student's courses only.
- `GET /me/timetable?date=YYYY-MM-DD` — Chronological timetable entries for `date` (`[]` on empty day).
- `GET /me/attendance` — Per-course attendance summary (`percentage: null` when `totalSessions == 0`).
- **Server-side Ownership Guard**: Passing `?userId=<other>` or `/students/<other>/*` returns `403 Forbidden`.

### Deterministic Failure & Reset Controls
```powershell
# Inspect current server & active session state
curl http://localhost:3001/debug/state

# Force 401 Unauthorized on next API call (expired session test)
curl -X POST http://localhost:3001/debug/expire-token

# Force deterministic timeout (> 5s mobile client timeout)
curl -X POST http://localhost:3001/debug/mode -H "Content-Type: application/json" -d '{"mode":"timeout","delayMs":12000}'

# Reset server to clean normal state & clear active tokens
curl -X POST http://localhost:3001/debug/reset
```

---

## 6. Architecture, State & Cache Strategy

- **Clean Layered Separation**: `UI` → `AppController` → `AcademicRepository` → `ApiClient` / `LocalCacheStore` / `TokenStore`.
- **Secure Credential Storage**: Session token and user identity are stored in Android Keystore via `flutter_secure_storage`.
- **Per-User Cache Namespacing**: Every cached entry is keyed by `cache:<userId>:<resource>` with `CacheMetadata` (`userId`, `resourceKey`, `lastSuccessfulFetch`).
- **Atomic Cache Replacement**: Cache is updated **only** on a valid `200 OK` response. Failed refreshes (offline, timeout, 5xx) preserve existing valid cache and show an honest `Offline • Showing cached data` banner + `Last updated:` timestamp.
- **Honest Initial Offline State**: If offline with no prior cache, the app renders an explicit Retry error view—never fabricated placeholder records.
- **Zero-Leak Logout & Account Switching**:
  1. `_sessionEpoch` increments immediately so any in-flight async calls from the prior user are discarded.
  2. In-memory state is wiped synchronously before transitioning to `LoginScreen`.
  3. `TokenStore.clearSession()` and `LocalCacheStore.clearUserCache(prevUserId)` purge all persisted credentials and user cache.
  4. `MainShell` is keyed by `ValueKey(userId)`, forcing Flutter to mount a fresh widget tree for the new student.

---

## 7. Running Automated Tests

### Mock Server API Tests (5 tests)
```powershell
npm --prefix mock-server test
```

### Flutter Static Analysis & Unit/Widget Tests
```powershell
cd mobile_app
flutter analyze
flutter test
```

---

## 8. Assumptions, Known Limitations & AI Disclosure

- **Assumptions**: Local mock server runs on the developer's host machine during demo/evaluation; all student data is strictly fictional.
- **Known Limitations**:
  - Mock server stores active tokens in memory (restarting the Node process resets tokens, which is intentional for reproducible demos).
  - Manual checks (Android Airplane Mode toggle, OS force-stop kill/relaunch, and physical/emulator screen recording) must be executed on an Android emulator or device as documented in [TEST_EVIDENCE.md](TEST_EVIDENCE.md).
- **AI / Tool Assistance Disclosure**: AI coding assistance was used to draft the PRD, scaffold the layered Flutter/Node.js codebase, and generate automated unit/widget/API test suites. All generated code, API contracts, security guards, and test cases were reviewed and verified via `npm test`, `flutter analyze`, and `flutter test`.

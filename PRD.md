# Product Requirements Document (PRD)
## Academic Student Companion (APP-01)

| Metadata | Details |
| :--- | :--- |
| **Project Name** | Academic Student Companion |
| **Assessment Code** | APP-01 / Mobile App Development (Neirah Tech Solution) |
| **Target Platform** | Android-first Mobile Application + Local Mock REST API |
| **Timeline / Effort** | 5 calendar days (Suggested effort: 12–16 hours) |
| **Document Version** | 1.0 |

---

## 1. Executive Summary & Objectives

An education provider requires an **Android-first mobile application** that allows students to securely view their enrolled **courses**, **daily timetables**, and **attendance records** while strictly isolating each student's data from every other student.

### Core Objectives
1. **Complete Core Workflow**: Deliver an independently demonstrable mobile prototype backed by a reproducible local mock REST API.
2. **Strict Data Isolation & Privacy**: Authenticate students server-side, store session tokens securely on-device, partition local caches per user, and guarantee zero cross-account data leakage during logout or account switching.
3. **Offline-First Resilience**: Persist the last successful timetable and attendance per user, clearly distinguish cached data from live data (offline badge + last updated timestamp), never overwrite valid cache with a failed refresh, and never fabricate data on an uncached offline launch.
4. **Recoverable Error Handling**: Gracefully handle invalid credentials, `401 Unauthorized` (expired/revoked sessions), network timeouts, and empty states without crashing.
5. **Evaluation Readiness**: Directly satisfy every item in the 100-mark assessment rubric, including automated tests, test evidence logs, APK/build reproducibility, and a 3–5 minute demo flow.

---

## 2. Rubric Alignment (100 Marks)

| Assessment Criterion | Weight | How This PRD Addresses It |
| :--- | :---: | :--- |
| **Required functionality & API integration** | 30 | Full login, home dashboard, searchable courses + detail, date-selectable timetable, attendance summary with zero-session state, and REST integration (`POST /login`, `GET /me/*`, `POST /logout`). |
| **Mobile architecture & state handling** | 20 | Layered Clean Architecture (UI → State/ViewModel → Repository → Remote/Local Data Sources), strict separation of concerns, deterministic state transitions (`loading`, `content`, `empty`, `error`, `offline_cached`). |
| **Resilience, data privacy & edge cases** | 20 | Server-side auth enforcement, secure token storage, per-user cache namespaces, atomic cache writes, logout wipe, kill/relaunch persistence, deterministic `401` and `timeout` recovery. |
| **Usability & accessibility** | 15 | Consistent bottom navigation, semantic labels/content descriptions, 48dp+ touch targets, dynamic font scaling, responsive verification on 2 distinct screen sizes. |
| **Tests, build & documentation** | 15 | Unit + widget/UI + API tests, reproducible APK build, runnable mock server with reset script, test evidence table, and complete README + 3–5 min demo recording. |

---

## 3. System Architecture & Technology Choices

### 3.1 Recommended Tech Stack
Choose **one** mobile framework (based on your strongest proficiency):
- **Option A — Flutter (Recommended for speed + cross-size UI testing)**: Flutter 3.x, Riverpod or Bloc for state management, `dio` for HTTP + interceptors, `flutter_secure_storage` for tokens, `hive` or `sqflite`/`shared_preferences` (namespaced by `userId`) for cache.
- **Option B — React Native (Expo / CLI)**: TypeScript, Zustand or React Query, `axios`, `expo-secure-store`, `AsyncStorage` / `MMKV` (namespaced by `userId`).
- **Option C — Native Android**: Kotlin, Jetpack Compose, ViewModel + StateFlow, Retrofit + OkHttp, EncryptedSharedPreferences / DataStore + Room.

**Local Mock REST API**:
- **Node.js + Express** (or **FastAPI** in Python) — zero external paid services, single command startup (`npm start` / `uvicorn`), in-memory deterministic fixtures with a `/debug/reset` endpoint.

### 3.2 Layered Mobile Architecture
```mermaid
flowchart TD
    UI["UI Layer (Screens & Reusable Widgets)"] --> State["State Management Layer (ViewModels / Providers)"]
    State --> Repo["Repository Layer (AuthRepo, CourseRepo, TimetableRepo, AttendanceRepo)"]
    Repo --> Remote["Remote Data Source (HTTP Client + Auth Interceptor)"]
    Repo --> Local["Local Cache Source (Per-User Namespaced Storage)"]
    Repo --> Secure["Secure Token Storage (Keystore / Encrypted)"]
    Remote --> MockAPI["Local Mock REST API (Node/Express or FastAPI)"]
```

**Architectural Rules**:
- UI components **never** make HTTP calls or read storage directly.
- Auth tokens are injected via a centralized HTTP interceptor; any `401` response triggers a centralized session-expiry handler that clears session state and navigates to a recoverable Login screen.
- All cache read/write operations require an explicit `userId` parameter.

---

## 4. Navigation Flow & Screen Specifications

```mermaid
flowchart LR
    Splash["Splash / Session Check"] -->|Valid Token| Home["Home Dashboard"]
    Splash -->|No Token / Expired| Login["Sign-In Screen"]
    Login -->|POST /login Success| Home
    Home <--> Courses["Courses List"]
    Courses --> CourseDetail["Course Detail"]
    Home <--> Timetable["Timetable"]
    Home <--> Attendance["Attendance"]
    Home -->|Logout| LogoutConfirm["Clear Token + User Cache + In-Memory State"]
    LogoutConfirm --> Login
```

### 4.1 Screen 1: Sign-In Screen
- **Inputs**: Student Email/Username, Password (with visibility toggle), Sign-In CTA button.
- **Demo Helper (Optional / Dev-friendly)**: Clear helper note or quick-fill buttons for the two fixture student accounts (strictly fictional test data, clearly labeled as demo fixtures).
- **States**:
  - *Idle / Input*: Client-side validation for empty fields.
  - *Submitting*: Disabled button + inline progress indicator.
  - *Invalid Credentials (401 on login)*: Inline accessible error banner ("Invalid email or password. Please try again.") — inputs remain editable.
  - *Session Expired Redirect (401 from API)*: Banner explaining "Your session expired. Please sign in again."
  - *Network / Timeout Error*: Clear error message with Retry option; never crashes.
- **Security**: On successful login, store auth token in encrypted/secure storage and `userId` + user profile in session state.

### 4.2 Screen 2: Home Dashboard
- **Displays**:
  - Greeting with **authenticated student's full name** (and Student ID).
  - **Enrolled Course Count** summary card (tappable → navigates to Courses tab).
  - **Today's Timetable** preview (chronological list of today's sessions with time, course code, title, and room/location; or empty-day message if no classes today).
  - **Offline Banner** (visible only when offline or displaying cached data) with **Last Updated Timestamp** (e.g., `Offline • Last updated: 12 Dec, 14:30`).
  - **Logout** button in AppBar (with confirmation dialog or immediate safe logout).
- **Actions**: Pull-to-refresh fetches fresh courses and today's timetable.

### 4.3 Screen 3: Courses List & Course Detail
- **Course List**:
  - Search bar at top filtering live by **course code**, **course title**, or **instructor name** (case-insensitive, with clear button).
  - Each card displays: `courseCode`, `title`, `instructor`.
  - States: Loading skeleton/spinner, Content list, Empty search result state ("No courses match '<query>'"), Error state with Retry.
- **Course Detail**:
  - Displays full `courseCode`, `title`, `instructor`, optional schedule summary / department / credits from fixture, and quick link or snippet of attendance for that course.
  - Accessible back navigation.

### 4.4 Screen 4: Timetable
- **Date Selector**:
  - Horizontal date strip or date picker allowing navigation between dates (Previous/Next day + quick "Today" button + calendar picker).
  - Must easily reach a fixture day with multiple sessions AND a fixture **empty day** (e.g., weekend or designated empty fixture date).
- **Session List**:
  - Sorted **chronologically** by `startTime` ascending.
  - Each item displays: `startTime – endTime`, `courseCode`, `courseTitle`, `location` (building/room), and `instructor`.
- **Refresh & Cache Rules**:
  - Pull-to-refresh (plus a visible Refresh icon button for accessibility/emulator ease) requests fresh records for the selected date.
  - **Atomic Replace Rule**: Only replace cached timetable data when the API returns `200 OK` with valid parsed payload. On failure (offline, timeout, 500), keep existing cached data intact and show a non-destructive toast/snackbar + offline indicator.
- **States**:
  - *Loading*: Spinner/skeleton (never wipes valid cache during pull-to-refresh).
  - *Content (Live)*: Fresh records, no offline indicator.
  - *Content (Offline / Cached)*: Cached records + prominent **Offline Indicator** + **Last Updated Timestamp**.
  - *Empty Day*: Honest empty state ("No classes scheduled for <formatted date>").
  - *Initial Offline (No Cache)*: Honest error state ("You're offline and no saved timetable is available.") with a **Retry** button. Never show fabricated/placeholder classes.

### 4.5 Screen 5: Attendance Summary
- **Per-Course Attendance Cards**:
  - Course code & title.
  - Attended / Total sessions (e.g., `8 / 10 sessions`).
  - Calculated percentage (e.g., `80%`) with visual progress bar.
  - **Defined Zero-Session State**: When `totalSessions == 0`, display `0 / 0 sessions`, badge `"No sessions yet"` (or `"N/A"`), progress bar at 0%, and **never** `NaN%`, `Infinity%`, or divide-by-zero crash.
- **Refresh & Cache Rules**:
  - Persisted separately per user.
  - Pull-to-refresh updates cache only on `200 OK`.
  - When offline with cache: show cached values + offline badge + last updated timestamp.
  - When offline without cache: show honest empty/error state with Retry button.

---

## 5. Data Models & Schemas

All required entities from the specification must be explicitly modeled:

### 5.1 `User`
```json
{
  "userId": "stu_001",
  "email": "it24100076@gmail.com",
  "fullName": "Jathusagini",
  "studentCode": "IT24100076"
}
```

### 5.2 `Course`
```json
{
  "courseCode": "CS101",
  "title": "Introduction to Programming",
  "instructor": "Dr. Nimal Fernando",
  "credits": 3,
  "description": "Foundational algorithms, data types, and structured problem solving."
}
```

### 5.3 `TimetableEntry`
```json
{
  "entryId": "tt_001",
  "userId": "stu_001",
  "courseCode": "CS101",
  "courseTitle": "Introduction to Programming",
  "localDisplayDate": "2026-12-14",
  "startTime": "09:00",
  "endTime": "10:30",
  "location": "Engineering Block - Room 204",
  "instructor": "Dr. Nimal Fernando"
}
```

### 5.4 `AttendanceSummary`
```json
{
  "userId": "stu_001",
  "courseCode": "CS101",
  "courseTitle": "Introduction to Programming",
  "attendedSessions": 8,
  "totalSessions": 10,
  "percentage": 80.0
}
```
*(Note: When `totalSessions == 0`, `percentage` is `null` and UI renders the defined zero-session state.)*

### 5.5 `CacheMetadata`
```json
{
  "userId": "stu_001",
  "resourceKey": "timetable:2026-12-14",
  "lastSuccessfulFetch": "2026-12-14T08:45:12.000Z",
  "schemaVersion": 1
}
```

---

## 6. Mock REST API Specification & Fixture Design

### 6.1 Base Configuration
- **Local URL**: `http://10.0.2.2:3001` (Android Emulator) / `http://localhost:3001` (with `adb reverse tcp:3001 tcp:3001` for physical device).
- **Auth Header**: `Authorization: Bearer <token>` on all `/me/*` endpoints.

### 6.2 Endpoints Contract

| Method | Endpoint | Auth | Description | Responses |
| :---: | :--- | :---: | :--- | :--- |
| `POST` | `/login` | No | Authenticates user with `{ email, password }`. Returns `{ token, user }`. | `200 OK`, `401 Unauthorized` |
| `POST` | `/logout` | Yes | Revokes active token server-side. | `200 OK`, `401 Unauthorized` |
| `GET` | `/me/courses` | Yes | Returns courses owned by authenticated user only. | `200 OK`, `401 Unauthorized` |
| `GET` | `/me/timetable?date=YYYY-MM-DD` | Yes | Returns chronological timetable entries for the authenticated user on `date`. Returns `[]` for an empty day. | `200 OK`, `400 Bad Request`, `401 Unauthorized` |
| `GET` | `/me/attendance` | Yes | Returns attendance summaries for the authenticated user's courses. | `200 OK`, `401 Unauthorized` |

### 6.3 Server-Side Authorization & Ownership Enforcement
- The server resolves `userId` **strictly from the Bearer token**.
- If a client attempts to pass an altered query parameter (e.g., `GET /me/timetable?date=2026-12-14&userId=stu_002` or `GET /students/stu_002/attendance`), the server **must reject** the tampered request with `403 Forbidden` (if `userId` param does not match token owner) or `404`/`401` — never returning another student's data.
- **No client-side filtering alone** is used for authorization.

### 6.4 Reproducible Seed Data (Disjoint Users)

| Attribute | Student A (`stu_001`) | Student B (`stu_002`) |
| :--- | :--- | :--- |
| **Name** | Jathusagini | Thanusagini |
| **Email** | `it24100076@gmail.com` | `it24100077@gmail.com` |
| **Password** | `200377800095` | `200377800096` |
| **Courses (3 disjoint)** | `CS101` (Intro to Programming), `CS102` (Data Structures), `MA105` (Discrete Math) | `BUS201` (Financial Accounting), `BUS202` (Marketing Principles), `EC204` (Microeconomics) |
| **Timetable Entries** | 5 entries across active dates (e.g., 3 on Today, 2 on Tomorrow) | 5 completely different entries with different rooms & times |
| **Attendance Fixtures** | `CS101`: **8/10** (80%), `CS102`: **9/10** (90%), `MA105`: **0/0** (Zero-session state) | `BUS201`: **6/8** (75%), `BUS202`: **10/10** (100%), `EC204`: **4/10** (40%) |
| **Empty Day** | Designated empty date (e.g., Sunday or `Today + 2 days`) returns `[]` | Designated empty date returns `[]` |

### 6.5 Deterministic Failure & Reset Controls (No Randomness)
Provide explicit, documented ways to trigger failures during demos and tests:

| Failure Mode | Trigger Mechanism | Expected Server Behavior |
| :--- | :--- | :--- |
| **Expired Session (`401`)** | `POST /debug/expire-token` (or header `x-mock-scenario: 401`) | Immediately invalidates current token; next `/me/*` call returns `401 Unauthorized` with `{ "error": "TOKEN_EXPIRED", "message": "Session expired" }`. |
| **Slow Response / Timeout** | `POST /debug/mode` with `{ "mode": "timeout", "delayMs": 12000 }` (or header `x-mock-scenario: timeout`) | Delays response beyond mobile client timeout (e.g., client timeout = `5s`, server delay = `12s`) to deterministically trigger client timeout handling. |
| **Normal Mode / Reset** | `POST /debug/reset` | Resets all tokens, restores seed fixtures, and sets mode back to `normal`. |
| **Forbidden Cross-User Access** | Passing `?userId=stu_002` while authenticated as `stu_001` | Returns `403 Forbidden` with `{ "error": "FORBIDDEN", "message": "Access to another student record is denied" }`. |

---

## 7. Offline, Caching, Security & Lifecycle Rules

### 7.1 Cache Policy
1. **Per-User Namespace**: All cached keys MUST be prefixed with `userId` (e.g., `cache:${userId}:timetable:${date}`, `cache:${userId}:attendance`, `cache:${userId}:courses`, `cache:${userId}:meta:${resource}`).
2. **Atomic Write on Success Only**: Write to cache **only** when HTTP status is `200 OK` and JSON schema validation passes. Never overwrite valid cached data with empty or error responses on a failed refresh.
3. **Honest Offline Presentation**:
   - Cached data is **never** presented as live.
   - Whenever displaying cached data while offline or after a failed refresh, render a visible **Offline / Cached Data Banner** + formatted `lastSuccessfulFetch` timestamp.
4. **Initial Offline Launch (Cold Cache)**:
   - If the user has never fetched a resource (or cache is empty) and the device is offline, display an honest empty/error screen with a **Retry** button. Never fabricate or hardcode fallback timetable/attendance rows.

### 7.2 Lifecycle & Logout Isolation
1. **Kill & Relaunch**:
   - After fetching data, killing the app process and relaunching must restore the authenticated session (from secure token storage) and render cached timetable/attendance when offline without losing state.
2. **Logout Sequence (Strict Ordering)**:
   1. Attempt optional `POST /logout` (best-effort; do not block logout if offline).
   2. Delete auth token from secure storage.
   3. Purge all cached entries belonging to the current `userId`.
   4. Reset all in-memory state providers/ViewModels to initial empty state.
   5. Replace navigation stack with Sign-In screen (`pushAndRemoveUntil` / `reset`).
3. **Account Switch Guarantee**:
   - Logging in as Student B immediately after Student A must **never** display Student A's name, courses, timetable, or attendance—not even for a single frame during loading.

---

## 8. Usability, Accessibility & Responsive Requirements

1. **Consistent Navigation**: Persistent bottom navigation bar with 4 tabs (`Home`, `Courses`, `Timetable`, `Attendance`) with active-state indicators and clear labels.
2. **Accessibility (a11y)**:
   - Meaningful semantic labels / `contentDescription` on all icons, date arrows, refresh buttons, search clear button, and status badges.
   - Minimum touch target size of `48x48 dp`.
   - Sufficient color contrast (WCAG AA ≥ 4.5:1 for normal text).
   - Graceful layout under increased system font scale (e.g., 1.3x) without text clipping or overflow.
3. **Two Screen-Size Verification**:
   - **Compact Phone**: e.g., `360 x 640 dp` (Small Android Emulator) — no horizontal overflow, readable cards, accessible date picker.
   - **Large Phone / Tablet**: e.g., `412 x 915 dp` (Pixel 7/8) or `800 x 1280 dp` (Tablet) — clean spacing, responsive grid/max-width constraints.

---

## 9. Testing Strategy & Acceptance Criteria Matrix

### 9.1 Mandatory Acceptance Criteria (From Brief)
| ID | Requirement | Verification Method |
| :---: | :--- | :--- |
| **AC-01** | After a successful fetch, airplane mode shows cached timetable & offline status; initial offline use shows an honest empty/error state. | Manual E2E (Airplane mode) + Automated Repository/Widget test |
| **AC-02** | Switching user accounts does not reveal the previous user's attendance or cached records (even briefly). | Manual E2E (Jathusagini → Logout → Thanusagini) + Automated Logout/Cache isolation test |
| **AC-03** | A `401` or `timeout` leads to a recoverable state without crashing. | Automated HTTP/ViewModel test + Manual E2E via `/debug/expire-token` and `/debug/mode` |
| **AC-04** | Timetable date and attendance values match fixtures after refresh. | Automated API + Integration test + Manual E2E |

### 9.2 Additional Edge-Case Tests
- **TC-05 (Authorization Tampering)**: Student A token calling `/me/timetable?userId=stu_002` → `403 Forbidden`, zero data leaked.
- **TC-06 (Zero-Session Attendance)**: `MA105` (`0/0`) renders `"No sessions yet"` / `"N/A"` without `NaN%`.
- **TC-07 (Empty Day)**: Selecting empty fixture date renders honest empty-day state.
- **TC-08 (Failed Refresh Preserves Cache)**: Pull-to-refresh while server is in `timeout` mode keeps previously cached timetable intact and displays error/offline notice.
- **TC-09 (Kill & Relaunch)**: Force-stop app after fetch → turn on Airplane Mode → relaunch → cached data + offline banner + timestamp still shown.
- **TC-10 (Course Search)**: Searching by code, title, or instructor filters accurately and shows empty search state when no match.

### 9.3 Required Test Evidence Table Format (for Submission)
Every acceptance criterion must be documented in `TEST_EVIDENCE.md` using this exact schema:

| Test ID | Preconditions | Action / Input | Expected Result | Actual Result | Pass / Fail |
| :--- | :--- | :--- | :--- | :--- | :---: |
| `AC-01a` | Logged in as Jathusagini, timetable fetched online | Enable Airplane Mode, open Timetable | Cached timetable, offline badge & last updated timestamp shown | *(Fill after run)* | *(Pass/Fail)* |

Also include:
- Exact CLI commands for running all automated tests (mobile + mock server).
- Explicit explanation of manual-only checks (e.g., Airplane mode toggle, process kill/relaunch, two screen-size visual checks).
- Honest reporting of any failed or unfinished tests.

---

## 10. Deliverables & 5-Day Execution Plan

### 10.1 Submission Deliverables Checklist
- [ ] **Git Repository** (clean commit history, no secrets committed).
- [ ] **README.md**: Setup instructions, exact dependency versions, sample credentials, seed/fixture data summary, assumptions, known limitations, Android build/install instructions, test commands, and AI/tool assistance disclosure.
- [ ] **Architecture & Cache Policy Doc**: Screen/navigation flow diagram, API fixture configuration, state & cache strategy.
- [ ] **Runnable Mock API**: Included in `/mock-server` with seed data, deterministic failure endpoints, and reset instructions.
- [ ] **Android Build**: Reproducible debug/release APK (or exact build command + verified APK).
- [ ] **Automated Tests**: Unit tests (cache policy, attendance math/zero-state, state transitions), Widget/UI tests, and Mock API auth/isolation tests.
- [ ] **Test Evidence (`TEST_EVIDENCE.md`)**: Completed table + screenshots/logs of app state and mock server state after each action + two screen-size screenshots.
- [ ] **3–5 Minute Screen Recording**: Demonstrating fresh login, home/courses/search, timetable + empty day, attendance (including `8/10` and `0/0`), offline + kill/relaunch + reconnect refresh, `401`/timeout recovery, and logout + account switch with zero leakage.

### 10.2 Recommended 5-Day Schedule (12–16 Hours Total)
- **Day 1 (3 hrs)**: Finalize stack, build & unit-test the **Mock REST API** with disjoint fixtures, server-side auth enforcement, and `/debug/*` failure/reset controls.
- **Day 2 (3–4 hrs)**: Set up Mobile App architecture, secure token storage, per-user cache layer, HTTP client + 401/timeout handling, and **Login + Home** screens.
- **Day 3 (3–4 hrs)**: Build **Courses (List + Search + Detail)**, **Timetable (Date picker + Empty day + Pull-to-refresh)**, and **Attendance (Percentage + Zero-session state)** with offline indicators and last-updated timestamps.
- **Day 4 (2–3 hrs)**: Implement strict logout/account-switch cleanup, accessibility polish, two screen-size responsive checks, and write **Automated Unit/UI/API Tests**.
- **Day 5 (2 hrs)**: Run full E2E verification on Android emulator/device (including kill/relaunch & airplane mode), fill `TEST_EVIDENCE.md`, build APK, record 3–5 min demo video, and polish `README.md`.

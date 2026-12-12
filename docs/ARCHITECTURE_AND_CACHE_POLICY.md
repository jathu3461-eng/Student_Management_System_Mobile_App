# Architecture, Navigation Flow & Cache Policy

## 1. Screen & Navigation Flow

```mermaid
flowchart TD
    Launch["App Launch / Process Restart"] --> Restore{"Restore Session from Android Keystore?"}
    Restore -->|No Token| Login["Sign-In Screen\n(Invalid credentials & 401 recovery)"]
    Restore -->|Valid Token + User| Shell["MainShell (Keyed by ValueKey(userId))"]
    Login -->|POST /login 200 OK| Shell

    subgraph MainShell["Bottom Navigation Shell"]
        Home["Home Tab\n• Student name & ID\n• Enrolled course count\n• Today's timetable\n• Offline banner"]
        Courses["Courses Tab\n• Live search (code/title/instructor)\n• Course list"]
        Timetable["Timetable Tab\n• Date picker & quick chips\n• Chronological sessions & location\n• Empty-day & offline states"]
        Attendance["Attendance Tab\n• Attended / Total sessions\n• Percentage & progress bar\n• Defined 0/0 zero-session state"]
    end

    Courses -->|Tap Course| Detail["Course Detail Screen\n• Code, title, instructor, credits\n• Attendance snapshot"]
    Shell -->|Any API 401| Wipe["Wipe Token + User Cache + In-Memory State"]
    Shell -->|Logout Confirmed| Wipe
    Wipe --> Login
```

## 2. Layered Architecture

| Layer | Directory | Responsibilities |
| :--- | :--- | :--- |
| **UI Layer** | `mobile_app/lib/ui/` | Stateless/stateful Material 3 screens, accessible semantics, pull-to-refresh, offline banners, empty/error states. Never accesses HTTP or storage directly. |
| **State Layer** | `mobile_app/lib/state/` | `AppController` (`ChangeNotifier`) holding `ResourceState<T>` for each domain resource, search query, selected date, `_sessionEpoch` race guard, and centralized `401` / logout cleanup. |
| **Repository Layer** | `mobile_app/lib/data/academic_repository.dart` | Coordinates remote API calls with per-user cache reads/writes and atomic replacement rules. |
| **Data Sources** | `mobile_app/lib/data/` | `ApiClient` (`http` with 5s timeout & typed error mapping), `FlutterSecureTokenStore` (Android Keystore), `LocalCacheStore` (per-user `SharedPreferences` namespace). |
| **Models** | `mobile_app/lib/models/` | Immutable typed models: `User`, `Course`, `TimetableEntry`, `AttendanceSummary`, `CacheMetadata`. |

## 3. State & Cache Strategy

1. **Per-User Namespacing**:
   - Every cache key is strictly prefixed with `cache:<userId>:`:
     - `cache:<userId>:courses`
     - `cache:<userId>:timetable:<YYYY-MM-DD>`
     - `cache:<userId>:attendance`
   - Every cached payload embeds `CacheMetadata { userId, resourceKey, lastSuccessfulFetch }`.
   - Reads verify `meta.userId == requestedUserId` before returning data.
2. **Atomic Write on Valid Success Only**:
   - Cache is written **only** after a `200 OK` response parses cleanly.
   - Failed refreshes (offline, timeout, 5xx) **never overwrite** previously valid cache.
3. **Honest Offline & Cold-Start Behavior**:
   - Cached responses return `FetchResult(isFromCache: true, lastUpdated: ..., refreshWarning: ...)`.
   - Screens always display `OfflineBanner` (`Offline • Showing cached data` + `Last updated: <local timestamp>`) whenever `isOfflineCached == true`.
   - Cold offline launch without prior cache throws `OfflineException` and displays `ErrorRetryView` with a **Retry** button — never fabricated placeholder data.
4. **Zero-Leak Logout & Account Switching**:
   - `_sessionEpoch` increments immediately so any in-flight HTTP response from the previous student is ignored.
   - In-memory state is synchronously reset before awaiting disk/network I/O.
   - `TokenStore.clearSession()` deletes encrypted token + user profile; `LocalCacheStore.clearUserCache(prevUserId)` removes every key with prefix `cache:<prevUserId>:`.
   - `MainShell` is keyed by `ValueKey(currentUser.userId)` so switching accounts mounts a completely fresh Flutter widget subtree.

# Test Evidence Log — Academic Student Companion (APP-01)

## 1. Automated Test Commands

```powershell
# 1. Mock REST API automated tests (auth, disjoint fixtures, 403 tampering, empty day, 401/timeout)
npm --prefix mock-server test

# 2. Flutter static analysis
cd mobile_app; flutter analyze

# 3. Flutter unit, repository cache, lifecycle kill/relaunch, widget & 2-screen-size responsive tests (11 tests)
cd mobile_app; flutter test

# 4. Live Mock Server E2E fixture-state evidence capture
node mock-server/scripts/e2e_evidence.js
```

> Full captured HTTP + `/debug/state` output is saved in [`docs/FIXTURE_SERVICE_EVIDENCE.log`](docs/FIXTURE_SERVICE_EVIDENCE.log).

---

## 2. Acceptance Criteria & Edge-Case Evidence Matrix

| Test ID | Preconditions | Action / Input | Expected Result | Actual Result | Pass / Fail |
| :--- | :--- | :--- | :--- | :--- | :---: |
| **AC-01a** | Logged in as Jathusagini (`it24100076@gmail.com`), timetable fetched online | Enable Airplane Mode (or disconnect mock server), refresh Timetable | Cached timetable displayed with `Offline • Showing cached data` banner and `Last updated:` timestamp | Verified in automated tests (`repository_cache_test.dart`, `widget_test.dart`); ready for emulator capture | **PASS (Automated)** |
| **AC-01b** | Fresh install / empty cache for user, device offline | Attempt to fetch timetable while offline | Honest error state with Retry button; zero fabricated/placeholder records | Verified in `repository_cache_test.dart` (`throws OfflineException`) | **PASS (Automated)** |
| **AC-02** | Logged in as Jathusagini, courses/timetable/attendance cached | Tap Logout → Confirm → Sign in as Thanusagini (`it24100077@gmail.com`) | Jathusagini's token & cache cleared; Thanusagini sees only `BUS201/202/EC204`; zero flash of Jathusagini's data | Verified in `repository_cache_test.dart` & `widget_test.dart` | **PASS (Automated)** |
| **AC-03a** | Logged in as Jathusagini | Trigger `POST /debug/expire-token`, then refresh any tab | `401` handled gracefully without crash; redirected to Sign-In with session expired message; re-login succeeds | Verified in `api.test.js` & `widget_test.dart` | **PASS (Automated)** |
| **AC-03b** | Logged in as Jathusagini | Trigger `POST /debug/mode` (`{"mode":"timeout","delayMs":12000}`), then pull-to-refresh | Client times out cleanly at 5s without crash; existing valid cache preserved with warning | Verified in `api.test.js` & `repository_cache_test.dart` | **PASS (Automated)** |
| **AC-04** | Server in `normal` mode | Refresh Timetable (Today, Tomorrow, +2 Days) and Attendance for Jathusagini | Timetable dates match fixtures (`3` today, `2` tomorrow, `0` on +2 days); Attendance shows `CS101` `8/10 (80%)` and `MA105` `0/0 (No sessions yet)` | Verified in `api.test.js` & `widget_test.dart` | **PASS (Automated)** |
| **TC-05** | Logged in as Jathusagini (`stu_001`) | Send `GET /me/timetable?userId=stu_002` and `GET /students/stu_002/attendance` | Server rejects tampered requests with `403 Forbidden` | Verified in `mock-server/test/api.test.js` | **PASS (Automated)** |
| **TC-06** | Logged in as Jathusagini | Render app at `360x640` (compact phone) and `800x1280` (tablet) | No layout overflow exceptions; readable & accessible controls | Verified in `mobile_app/test/widget_test.dart` | **PASS (Automated)** |
| **TC-07** | Logged in as Jathusagini online, cache populated | Simulate process kill & relaunch while offline → reconnect & refresh → trigger timeout | Session & cached data survive restart with Offline Banner + timestamp; reconnect clears banner; timeout preserves cache without crash | Verified in `mobile_app/test/widget_test.dart` (`Lifecycle: kill/relaunch...`) | **PASS (Automated)** |

---

## 3. Manual-Only Checks (Run on Android Emulator / Physical Device)

These checks depend on Android OS process lifecycle and network radio toggles and must be captured during your 3–5 minute demo video:

| Check ID | Procedure | Evidence to Capture | Status |
| :--- | :--- | :--- | :---: |
| **MAN-01 (Kill & Relaunch + Airplane Mode)** | 1. Login as Jathusagini online and verify Timetable + Attendance load.<br>2. Force-stop / swipe-kill the app from Android Recents.<br>3. Turn on **Airplane Mode**.<br>4. Relaunch app → verify session restores and cached Timetable + Attendance render with Offline Banner & Last Updated timestamp.<br>5. Turn off Airplane Mode → pull-to-refresh → verify Offline Banner disappears. | Screen recording + `GET /debug/state` output | Pending manual emulator run |
| **MAN-02 (Emulator 401 & Account Switch)** | 1. While logged in as Jathusagini, run `POST /debug/expire-token`.<br>2. Pull-to-refresh in app → verify redirect to Sign-In with expired-session notice.<br>3. Sign in as Thanusagini → verify zero Jathusagini data appears. | Screen recording + `GET /debug/state` output | Pending manual emulator run |
| **MAN-03 (Two Screen-Size Visual Check)** | Run app on a compact AVD (`360x640 dp`) and a large phone/tablet AVD (`412x915 dp` or `800x1280 dp`); verify font scaling (1.3x) and touch targets. | 2 screenshots (Home/Timetable on both sizes) | Pending manual emulator run |

# API Fixture Configuration & Failure Responses

## 1. Fixture Student Accounts (Disjoint Records)

### Student A — Jathusagini (`stu_001`)
- **Email**: `it24100076@gmail.com`
- **Password**: `200377800095`
- **Courses**: `CS101` (Intro to Programming), `CS102` (Data Structures & Algorithms), `MA105` (Discrete Mathematics)
- **Timetable**: 3 sessions on `today`, 2 sessions on `tomorrow`, 0 sessions on `today + 2 days` (empty day)
- **Attendance**: `CS101` (`8/10`, `80%`), `CS102` (`9/10`, `90%`), `MA105` (`0/0`, `percentage: null` → `"No sessions yet"`)

### Student B — Thanusagini (`stu_002`)
- **Email**: `it24100077@gmail.com`
- **Password**: `200377800096`
- **Courses**: `BUS201` (Financial Accounting), `BUS202` (Marketing Principles), `EC204` (Microeconomics)
- **Timetable**: 3 sessions on `today`, 2 sessions on `tomorrow`, 0 sessions on `today + 2 days` (empty day)
- **Attendance**: `BUS201` (`6/8`, `75%`), `BUS202` (`10/10`, `100%`), `EC204` (`4/10`, `40%`)

---

## 2. Documented Endpoint & Failure Fixture Responses

### `POST /login` — Invalid Credentials (`401 Unauthorized`)
```json
{
  "error": "INVALID_CREDENTIALS",
  "message": "Invalid email or password."
}
```

### `GET /me/*` — Expired / Revoked Session (`401 Unauthorized`)
Triggered reproducibly via `POST /debug/expire-token` or header `x-mock-scenario: 401`:
```json
{
  "error": "TOKEN_EXPIRED",
  "message": "Your session has expired. Please sign in again."
}
```

### `GET /me/timetable?userId=stu_002` (as `stu_001`) — Ownership Tampering (`403 Forbidden`)
```json
{
  "error": "FORBIDDEN",
  "message": "Access to another student record is denied."
}
```

### `GET /me/*` — Timeout / Slow Response (`504 Gateway Timeout`)
Triggered reproducibly via `POST /debug/mode` with `{"mode":"timeout","delayMs":12000}` (mobile client times out deterministically at `5s`):
```json
{
  "error": "GATEWAY_TIMEOUT",
  "message": "The server took too long to respond."
}
```

### `GET /me/timetable?date=<emptyDay>` — Empty Day (`200 OK`)
```json
{
  "userId": "stu_001",
  "date": "YYYY-MM-DD",
  "entries": [],
  "fetchedAt": "2026-12-12T11:30:00.000Z"
}
```

---

## 3. Resetting the Demonstration Environment

```powershell
# Reset server mode to normal, clear all active tokens, and restore seed fixtures
Invoke-RestMethod -Method Post http://localhost:3001/debug/reset
```

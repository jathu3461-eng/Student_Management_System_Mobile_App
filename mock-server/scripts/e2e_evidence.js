/**
 * Runs a full reproducible end-to-end verification against the local Express
 * mock server and prints both API responses and /debug/state snapshots after
 * each action (per Section 7 of the assessment brief).
 */
const { createApp } = require('../src/server');

async function run() {
  const { app } = createApp();
  const server = app.listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
  const { port } = server.address();
  const baseUrl = `http://127.0.0.1:${port}`;

  async function call(label, path, options = {}) {
    const res = await fetch(`${baseUrl}${path}`, options);
    const body = await res.json();
    const state = await (await fetch(`${baseUrl}/debug/state`)).json();
    console.log(`\n=== ${label} ===`);
    console.log(`HTTP ${res.status} ${options.method || 'GET'} ${path}`);
    console.log('Response:', JSON.stringify(body));
    console.log('Fixture Server State:', JSON.stringify(state));
    return { status: res.status, body };
  }

  try {
    const health = await (await fetch(`${baseUrl}/health`)).json();
    const { today, emptyDay } = health.fixtureDates;

    // 1. Invalid credentials rejected (401)
    await call('1. Rejected Login (Invalid Credentials)', '/login', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: 'it2100076@gmail.com', password: 'WrongPassword' }),
    });

    // 2. Valid login as Alice
    const aliceLogin = await call('2. Login as Alice (stu_001)', '/login', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: 'it2100076@gmail.com', password: '200377800095' }),
    });
    const aliceHeaders = { Authorization: `Bearer ${aliceLogin.body.token}` };

    // 3. Fetch Alice courses, today timetable, empty day, and attendance
    await call('3a. Fetch Alice Courses', '/me/courses', { headers: aliceHeaders });
    await call('3b. Fetch Alice Timetable (Today)', `/me/timetable?date=${today}`, {
      headers: aliceHeaders,
    });
    await call('3c. Fetch Alice Timetable (Empty Day)', `/me/timetable?date=${emptyDay}`, {
      headers: aliceHeaders,
    });
    await call('3d. Fetch Alice Attendance (includes 8/10 and 0/0)', '/me/attendance', {
      headers: aliceHeaders,
    });

    // 4. Altered request attempting to access Kasun's timetable (403 Forbidden)
    await call(
      '4. Rejected Tampered Request (Alice -> stu_002)',
      `/me/timetable?date=${today}&userId=stu_002`,
      { headers: aliceHeaders }
    );

    // 5. Deterministic 401 session expiry + recovery
    await call('5a. Trigger Deterministic Session Expiry', '/debug/expire-token', {
      method: 'POST',
    });
    await call('5b. Alice Request After Expiry (401)', '/me/courses', {
      headers: aliceHeaders,
    });

    // 6. Switch account to Kasun (disjoint courses & attendance)
    const kasunLogin = await call('6a. Switch Account -> Login as Kasun (stu_002)', '/login', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: 'it24100077@gmail.com', password: '200377800096' }),
    });
    const kasunHeaders = { Authorization: `Bearer ${kasunLogin.body.token}` };
    await call('6b. Fetch Kasun Courses (Disjoint)', '/me/courses', { headers: kasunHeaders });
    await call('6c. Fetch Kasun Attendance', '/me/attendance', { headers: kasunHeaders });

    // 7. Deterministic timeout simulation + reset
    await call('7a. Enable Deterministic Timeout Mode', '/debug/mode', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ mode: 'timeout', delayMs: 100 }),
    });
    await call('7b. Request Under Timeout Mode (504)', '/me/attendance', {
      headers: kasunHeaders,
    });
    await call('7c. Reset Mock Server Environment', '/debug/reset', {
      method: 'POST',
    });
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
}

run().catch((err) => {
  console.error(err);
  process.exit(1);
});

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
      body: JSON.stringify({ email: 'it24100076@gmail.com', password: 'WrongPassword' }),
    });

    // 2. Valid login as Jathusagini
    const student1Login = await call('2. Login as Jathusagini (stu_001)', '/login', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: 'it24100076@gmail.com', password: '200377800095' }),
    });
    const student1Headers = { Authorization: `Bearer ${student1Login.body.token}` };

    // 3. Fetch Jathusagini courses, today timetable, empty day, and attendance
    await call('3a. Fetch Jathusagini Courses', '/me/courses', { headers: student1Headers });
    await call('3b. Fetch Jathusagini Timetable (Today)', `/me/timetable?date=${today}`, {
      headers: student1Headers,
    });
    await call('3c. Fetch Jathusagini Timetable (Empty Day)', `/me/timetable?date=${emptyDay}`, {
      headers: student1Headers,
    });
    await call('3d. Fetch Jathusagini Attendance (includes 8/10 and 0/0)', '/me/attendance', {
      headers: student1Headers,
    });

    // 4. Altered request attempting to access Thanusagini's timetable (403 Forbidden)
    await call(
      '4. Rejected Tampered Request (Jathusagini -> stu_002)',
      `/me/timetable?date=${today}&userId=stu_002`,
      { headers: student1Headers }
    );

    // 5. Deterministic 401 session expiry + recovery
    await call('5a. Trigger Deterministic Session Expiry', '/debug/expire-token', {
      method: 'POST',
    });
    await call('5b. Jathusagini Request After Expiry (401)', '/me/courses', {
      headers: student1Headers,
    });

    // 6. Switch account to Thanusagini (disjoint courses & attendance)
    const student2Login = await call('6a. Switch Account -> Login as Thanusagini (stu_002)', '/login', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: 'it24100077@gmail.com', password: '200377800096' }),
    });
    const student2Headers = { Authorization: `Bearer ${student2Login.body.token}` };
    await call('6b. Fetch Thanusagini Courses (Disjoint)', '/me/courses', { headers: student2Headers });
    await call('6c. Fetch Thanusagini Attendance', '/me/attendance', { headers: student2Headers });

    // 7. Deterministic timeout simulation + reset
    await call('7a. Enable Deterministic Timeout Mode', '/debug/mode', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ mode: 'timeout', delayMs: 100 }),
    });
    await call('7b. Request Under Timeout Mode (504)', '/me/attendance', {
      headers: student2Headers,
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

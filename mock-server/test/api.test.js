const { describe, it, before, after, beforeEach } = require('node:test');
const assert = require('node:assert/strict');
const { createApp } = require('../src/server');

describe('Academic Student Companion Mock API', () => {
  let server;
  let baseUrl;
  let resetAll;

  before(async () => {
    const instance = createApp();
    resetAll = instance.resetAll;
    server = instance.app.listen(0);
    await new Promise((resolve) => server.once('listening', resolve));
    const { port } = server.address();
    baseUrl = `http://127.0.0.1:${port}`;
  });

  after(async () => {
    await new Promise((resolve) => server.close(resolve));
  });

  beforeEach(() => {
    resetAll();
  });

  async function login(email, password = '200377800095') {
    const res = await fetch(`${baseUrl}/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password }),
    });
    const body = await res.json();
    return { status: res.status, body };
  }

  it('authenticates both fixture accounts and rejects invalid credentials with 401', async () => {
    const alice = await login('it2100076@gmail.com', '200377800095');
    assert.equal(alice.status, 200);
    assert.equal(alice.body.user.userId, 'stu_001');
    assert.ok(alice.body.token);

    const kasun = await login('it24100077@gmail.com', '200377800096');
    assert.equal(kasun.status, 200);
    assert.equal(kasun.body.user.userId, 'stu_002');

    const bad = await login('it2100076@gmail.com', 'WrongPass');
    assert.equal(bad.status, 401);
    assert.equal(bad.body.error, 'INVALID_CREDENTIALS');
  });

  it('returns disjoint courses and attendance (including 8/10 and 0/0) per student', async () => {
    const alice = await login('it2100076@gmail.com', '200377800095');
    const kasun = await login('it24100077@gmail.com', '200377800096');

    const aliceCoursesRes = await fetch(`${baseUrl}/me/courses`, {
      headers: { Authorization: `Bearer ${alice.body.token}` },
    });
    const aliceCourses = await aliceCoursesRes.json();
    assert.equal(aliceCourses.courses.length, 3);

    const kasunCoursesRes = await fetch(`${baseUrl}/me/courses`, {
      headers: { Authorization: `Bearer ${kasun.body.token}` },
    });
    const kasunCourses = await kasunCoursesRes.json();
    assert.equal(kasunCourses.courses.length, 3);

    const aliceCodes = new Set(aliceCourses.courses.map((c) => c.courseCode));
    for (const c of kasunCourses.courses) {
      assert.equal(aliceCodes.has(c.courseCode), false, 'Courses must be disjoint');
    }

    const aliceAttRes = await fetch(`${baseUrl}/me/attendance`, {
      headers: { Authorization: `Bearer ${alice.body.token}` },
    });
    const aliceAtt = await aliceAttRes.json();
    const cs101 = aliceAtt.attendance.find((a) => a.courseCode === 'CS101');
    const ma105 = aliceAtt.attendance.find((a) => a.courseCode === 'MA105');
    assert.equal(cs101.attendedSessions, 8);
    assert.equal(cs101.totalSessions, 10);
    assert.equal(cs101.percentage, 80);
    assert.equal(ma105.totalSessions, 0);
    assert.equal(ma105.percentage, null);
  });

  it('enforces server-side ownership and blocks altered requests for another student (403)', async () => {
    const alice = await login('it2100076@gmail.com', '200377800095');

    const tamperedQuery = await fetch(`${baseUrl}/me/timetable?userId=stu_002`, {
      headers: { Authorization: `Bearer ${alice.body.token}` },
    });
    assert.equal(tamperedQuery.status, 403);

    const tamperedPath = await fetch(`${baseUrl}/students/stu_002/attendance`, {
      headers: { Authorization: `Bearer ${alice.body.token}` },
    });
    assert.equal(tamperedPath.status, 403);
  });

  it('returns chronological timetable entries and empty array for empty day', async () => {
    const health = await (await fetch(`${baseUrl}/health`)).json();
    const { today, emptyDay } = health.fixtureDates;

    const alice = await login('it2100076@gmail.com', '200377800095');
    const todayRes = await fetch(`${baseUrl}/me/timetable?date=${today}`, {
      headers: { Authorization: `Bearer ${alice.body.token}` },
    });
    const todayBody = await todayRes.json();
    assert.equal(todayRes.status, 200);
    assert.equal(todayBody.entries.length, 3);
    assert.ok(todayBody.entries[0].startTime <= todayBody.entries[1].startTime);
    assert.ok(todayBody.entries[1].startTime <= todayBody.entries[2].startTime);

    const emptyRes = await fetch(`${baseUrl}/me/timetable?date=${emptyDay}`, {
      headers: { Authorization: `Bearer ${alice.body.token}` },
    });
    const emptyBody = await emptyRes.json();
    assert.equal(emptyRes.status, 200);
    assert.deepEqual(emptyBody.entries, []);
  });

  it('supports deterministic 401 expiry, logout invalidation, and timeout simulation', async () => {
    const alice = await login('it2100076@gmail.com', '200377800095');

    // Deterministic 401 via /debug/expire-token
    await fetch(`${baseUrl}/debug/expire-token`, { method: 'POST' });
    const expiredRes = await fetch(`${baseUrl}/me/courses`, {
      headers: { Authorization: `Bearer ${alice.body.token}` },
    });
    assert.equal(expiredRes.status, 401);

    // Re-login and logout invalidates token
    const alice2 = await login('it2100076@gmail.com', '200377800095');
    const logoutRes = await fetch(`${baseUrl}/logout`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${alice2.body.token}` },
    });
    assert.equal(logoutRes.status, 200);

    const afterLogout = await fetch(`${baseUrl}/me/courses`, {
      headers: { Authorization: `Bearer ${alice2.body.token}` },
    });
    assert.equal(afterLogout.status, 401);

    // Deterministic timeout mode (short delay in test)
    const alice3 = await login('it2100076@gmail.com', '200377800095');
    await fetch(`${baseUrl}/debug/mode`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ mode: 'timeout', delayMs: 80 }),
    });
    const timeoutRes = await fetch(`${baseUrl}/me/attendance`, {
      headers: { Authorization: `Bearer ${alice3.body.token}` },
    });
    assert.equal(timeoutRes.status, 504);
  });
});

const express = require('express');
const cors = require('cors');
const crypto = require('crypto');
const { buildFixtures } = require('./fixtures');

function createApp() {
  const app = express();
  app.use(cors());
  app.use(express.json());

  let fixtures = buildFixtures();
  // Map<token, userId>
  const activeTokens = new Map();

  // Deterministic failure simulation state
  const serverState = {
    mode: 'normal', // 'normal' | 'force_401' | 'timeout' | 'slow'
    delayMs: 0,
    requestCount: 0,
  };

  function resetAll() {
    fixtures = buildFixtures();
    activeTokens.clear();
    serverState.mode = 'normal';
    serverState.delayMs = 0;
    serverState.requestCount = 0;
  }

  function sanitizeUser(user) {
    return {
      userId: user.userId,
      email: user.email,
      fullName: user.fullName,
      studentCode: user.studentCode,
    };
  }

  function extractToken(req) {
    const authHeader = req.headers.authorization || '';
    if (!authHeader.startsWith('Bearer ')) return null;
    return authHeader.slice('Bearer '.length).trim();
  }

  // Deterministic scenario & delay middleware (skips /health and /debug/*)
  app.use((req, res, next) => {
    if (req.path === '/health' || req.path.startsWith('/debug')) {
      return next();
    }

    serverState.requestCount += 1;

    const headerScenario = (req.headers['x-mock-scenario'] || '').toString().toLowerCase();
    const effectiveMode = headerScenario || serverState.mode;

    if (effectiveMode === 'force_401' || effectiveMode === '401') {
      return res.status(401).json({
        error: 'TOKEN_EXPIRED',
        message: 'Your session has expired. Please sign in again.',
      });
    }

    if (effectiveMode === 'timeout') {
      const delay = serverState.delayMs > 0 ? serverState.delayMs : 12000;
      return setTimeout(() => {
        if (!res.headersSent) {
          res.status(504).json({
            error: 'GATEWAY_TIMEOUT',
            message: 'The server took too long to respond.',
          });
        }
      }, delay);
    }

    if (effectiveMode === 'slow') {
      const delay = serverState.delayMs > 0 ? serverState.delayMs : 2500;
      return setTimeout(() => next(), delay);
    }

    return next();
  });

  // Authentication + ownership guard for /me/* endpoints
  function requireAuth(req, res, next) {
    const token = extractToken(req);
    if (!token || !activeTokens.has(token)) {
      return res.status(401).json({
        error: 'UNAUTHORIZED',
        message: 'Invalid or expired session token. Please sign in again.',
      });
    }

    const userId = activeTokens.get(token);
    const user = fixtures.users.find((u) => u.userId === userId);
    if (!user) {
      return res.status(401).json({
        error: 'UNAUTHORIZED',
        message: 'User account not found.',
      });
    }

    // Server-side ownership enforcement: reject altered requests attempting to read another student's data
    const requestedUserId = req.query.userId || req.query.studentId;
    if (requestedUserId && requestedUserId !== userId) {
      return res.status(403).json({
        error: 'FORBIDDEN',
        message: 'Access to another student record is denied.',
      });
    }

    req.authUser = user;
    req.authToken = token;
    return next();
  }

  // Health check
  app.get('/health', (req, res) => {
    res.json({
      status: 'ok',
      mode: serverState.mode,
      delayMs: serverState.delayMs,
      activeSessions: activeTokens.size,
      fixtureDates: fixtures.meta,
    });
  });

  // POST /login
  app.post('/login', (req, res) => {
    const { email, password } = req.body || {};
    if (!email || !password) {
      return res.status(400).json({
        error: 'VALIDATION_ERROR',
        message: 'Email and password are required.',
      });
    }

    const normalizedEmail = String(email).trim().toLowerCase();
    const user = fixtures.users.find(
      (u) => u.email.toLowerCase() === normalizedEmail && u.password === password
    );

    if (!user) {
      return res.status(401).json({
        error: 'INVALID_CREDENTIALS',
        message: 'Invalid email or password.',
      });
    }

    const token = `tok_${user.userId}_${crypto.randomBytes(16).toString('hex')}`;
    activeTokens.set(token, user.userId);

    return res.status(200).json({
      token,
      user: sanitizeUser(user),
    });
  });

  // POST /logout (optional per spec, revokes server token)
  app.post('/logout', requireAuth, (req, res) => {
    activeTokens.delete(req.authToken);
    return res.status(200).json({
      ok: true,
      message: 'Signed out successfully.',
    });
  });

  // GET /me/courses
  app.get('/me/courses', requireAuth, (req, res) => {
    const courses = fixtures.coursesByUser[req.authUser.userId] || [];
    return res.status(200).json({
      userId: req.authUser.userId,
      courses,
      fetchedAt: new Date().toISOString(),
    });
  });

  // GET /me/timetable?date=YYYY-MM-DD
  app.get('/me/timetable', requireAuth, (req, res) => {
    const date = (req.query.date || fixtures.meta.today).toString().trim();
    if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) {
      return res.status(400).json({
        error: 'INVALID_DATE',
        message: 'Query parameter "date" must use YYYY-MM-DD format.',
      });
    }

    const allEntries = fixtures.timetableByUser[req.authUser.userId] || [];
    const entries = allEntries
      .filter((item) => item.localDisplayDate === date)
      .sort((a, b) => a.startTime.localeCompare(b.startTime));

    return res.status(200).json({
      userId: req.authUser.userId,
      date,
      entries,
      fetchedAt: new Date().toISOString(),
    });
  });

  // GET /me/attendance
  app.get('/me/attendance', requireAuth, (req, res) => {
    const attendance = fixtures.attendanceByUser[req.authUser.userId] || [];
    return res.status(200).json({
      userId: req.authUser.userId,
      attendance,
      fetchedAt: new Date().toISOString(),
    });
  });

  // Explicitly block direct student-ID path tampering (e.g. /students/stu_002/timetable)
  app.all('/students/:studentId/*', requireAuth, (req, res) => {
    if (req.params.studentId !== req.authUser.userId) {
      return res.status(403).json({
        error: 'FORBIDDEN',
        message: 'Access to another student record is denied.',
      });
    }
    return res.status(404).json({
      error: 'NOT_FOUND',
      message: 'Use /me/* endpoints for authenticated student resources.',
    });
  });

  // ---- Deterministic Debug & Reset Endpoints for Demo / QA ----

  app.get('/debug/state', (req, res) => {
    res.json({
      mode: serverState.mode,
      delayMs: serverState.delayMs,
      requestCount: serverState.requestCount,
      activeSessionUsers: Array.from(activeTokens.values()),
      fixtureDates: fixtures.meta,
    });
  });

  app.post('/debug/mode', (req, res) => {
    const { mode, delayMs } = req.body || {};
    const allowed = ['normal', 'force_401', 'timeout', 'slow'];
    if (!allowed.includes(mode)) {
      return res.status(400).json({
        error: 'INVALID_MODE',
        message: `Mode must be one of: ${allowed.join(', ')}`,
      });
    }
    serverState.mode = mode;
    serverState.delayMs = typeof delayMs === 'number' && delayMs >= 0 ? delayMs : 0;
    return res.json({
      ok: true,
      mode: serverState.mode,
      delayMs: serverState.delayMs,
    });
  });

  app.post('/debug/expire-token', (req, res) => {
    const { token } = req.body || {};
    if (token) {
      activeTokens.delete(token);
    } else {
      activeTokens.clear();
    }
    return res.json({
      ok: true,
      message: 'Active token(s) invalidated. Next /me/* call will return 401.',
      remainingSessions: activeTokens.size,
    });
  });

  app.post('/debug/reset', (req, res) => {
    resetAll();
    return res.json({
      ok: true,
      message: 'Mock server state, tokens, and seed fixtures reset.',
      fixtureDates: fixtures.meta,
    });
  });

  return { app, resetAll };
}

module.exports = { createApp };

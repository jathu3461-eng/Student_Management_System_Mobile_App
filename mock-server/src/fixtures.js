/**
 * Reproducible seed fixtures for Academic Student Companion (APP-01).
 *
 * Two students with completely disjoint courses, timetables, and attendance
 * so account-switching isolation is immediately verifiable.
 */

function formatLocalDate(date) {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

function getRelativeDate(offsetDays = 0) {
  const d = new Date();
  d.setHours(0, 0, 0, 0);
  d.setDate(d.getDate() + offsetDays);
  return formatLocalDate(d);
}

function buildFixtures() {
  const today = getRelativeDate(0);
  const tomorrow = getRelativeDate(1);
  const emptyDay = getRelativeDate(2);

  const users = [
    {
      userId: 'stu_001',
      email: 'it24100076@gmail.com',
      password: '200377800095',
      fullName: 'Jathusagini',
      studentCode: 'IT24100076',
    },
    {
      userId: 'stu_002',
      email: 'it24100077@gmail.com',
      password: '200377800096',
      fullName: 'Thanusagini',
      studentCode: 'IT24100077',
    },
  ];

  const coursesByUser = {
    stu_001: [
      {
        courseCode: 'CS101',
        title: 'Introduction to Programming',
        instructor: 'Dr. Nimal Fernando',
        credits: 3,
        description:
          'Foundational algorithms, control flow, data types, and structured problem solving.',
      },
      {
        courseCode: 'CS102',
        title: 'Data Structures & Algorithms',
        instructor: 'Prof. Kavitha Raj',
        credits: 4,
        description:
          'Linear and non-linear data structures, recursion, sorting, and complexity analysis.',
      },
      {
        courseCode: 'MA105',
        title: 'Discrete Mathematics',
        instructor: 'Dr. Ruwan Jayasinghe',
        credits: 3,
        description:
          'Propositional logic, set theory, combinatorics, relations, and graph theory.',
      },
    ],
    stu_002: [
      {
        courseCode: 'BUS201',
        title: 'Financial Accounting',
        instructor: 'Ms. Dilani Perera',
        credits: 3,
        description:
          'Core accounting principles, ledgers, balance sheets, and financial statement analysis.',
      },
      {
        courseCode: 'BUS202',
        title: 'Marketing Principles',
        instructor: 'Mr. Suresh Bandara',
        credits: 3,
        description:
          'Consumer behavior, market segmentation, positioning, and brand strategy.',
      },
      {
        courseCode: 'EC204',
        title: 'Microeconomics',
        instructor: 'Dr. Anura Wijesekera',
        credits: 3,
        description:
          'Supply and demand, elasticity, market structures, and resource allocation.',
      },
    ],
  };

  // 5 timetable entries per student across today (3) and tomorrow (2).
  // emptyDay (today + 2) intentionally has 0 entries.
  const timetableByUser = {
    stu_001: [
      {
        entryId: 'tt_a_001',
        userId: 'stu_001',
        courseCode: 'CS101',
        courseTitle: 'Introduction to Programming',
        localDisplayDate: today,
        startTime: '09:00',
        endTime: '10:30',
        location: 'Engineering Block - Room 204',
        instructor: 'Dr. Nimal Fernando',
      },
      {
        entryId: 'tt_a_002',
        userId: 'stu_001',
        courseCode: 'CS102',
        courseTitle: 'Data Structures & Algorithms',
        localDisplayDate: today,
        startTime: '11:00',
        endTime: '12:30',
        location: 'Computing Lab 2',
        instructor: 'Prof. Kavitha Raj',
      },
      {
        entryId: 'tt_a_003',
        userId: 'stu_001',
        courseCode: 'MA105',
        courseTitle: 'Discrete Mathematics',
        localDisplayDate: today,
        startTime: '14:00',
        endTime: '15:30',
        location: 'Science Hall B',
        instructor: 'Dr. Ruwan Jayasinghe',
      },
      {
        entryId: 'tt_a_004',
        userId: 'stu_001',
        courseCode: 'CS102',
        courseTitle: 'Data Structures & Algorithms',
        localDisplayDate: tomorrow,
        startTime: '09:30',
        endTime: '11:00',
        location: 'Engineering Block - Room 108',
        instructor: 'Prof. Kavitha Raj',
      },
      {
        entryId: 'tt_a_005',
        userId: 'stu_001',
        courseCode: 'CS101',
        courseTitle: 'Introduction to Programming',
        localDisplayDate: tomorrow,
        startTime: '13:30',
        endTime: '15:00',
        location: 'Computing Lab 1',
        instructor: 'Dr. Nimal Fernando',
      },
    ],
    stu_002: [
      {
        entryId: 'tt_k_001',
        userId: 'stu_002',
        courseCode: 'BUS201',
        courseTitle: 'Financial Accounting',
        localDisplayDate: today,
        startTime: '08:30',
        endTime: '10:00',
        location: 'Business Wing - Room 301',
        instructor: 'Ms. Dilani Perera',
      },
      {
        entryId: 'tt_k_002',
        userId: 'stu_002',
        courseCode: 'BUS202',
        courseTitle: 'Marketing Principles',
        localDisplayDate: today,
        startTime: '10:30',
        endTime: '12:00',
        location: 'Management Auditorium',
        instructor: 'Mr. Suresh Bandara',
      },
      {
        entryId: 'tt_k_003',
        userId: 'stu_002',
        courseCode: 'EC204',
        courseTitle: 'Microeconomics',
        localDisplayDate: today,
        startTime: '15:00',
        endTime: '16:30',
        location: 'Business Wing - Room 112',
        instructor: 'Dr. Anura Wijesekera',
      },
      {
        entryId: 'tt_k_004',
        userId: 'stu_002',
        courseCode: 'EC204',
        courseTitle: 'Microeconomics',
        localDisplayDate: tomorrow,
        startTime: '10:00',
        endTime: '11:30',
        location: 'Business Wing - Room 205',
        instructor: 'Dr. Anura Wijesekera',
      },
      {
        entryId: 'tt_k_005',
        userId: 'stu_002',
        courseCode: 'BUS201',
        courseTitle: 'Financial Accounting',
        localDisplayDate: tomorrow,
        startTime: '14:00',
        endTime: '15:30',
        location: 'Seminar Room C',
        instructor: 'Ms. Dilani Perera',
      },
    ],
  };

  // Includes 8/10 as specified in the brief, plus a 0/0 zero-session course (MA105).
  const attendanceByUser = {
    stu_001: [
      {
        userId: 'stu_001',
        courseCode: 'CS101',
        courseTitle: 'Introduction to Programming',
        attendedSessions: 8,
        totalSessions: 10,
        percentage: 80.0,
      },
      {
        userId: 'stu_001',
        courseCode: 'CS102',
        courseTitle: 'Data Structures & Algorithms',
        attendedSessions: 9,
        totalSessions: 10,
        percentage: 90.0,
      },
      {
        userId: 'stu_001',
        courseCode: 'MA105',
        courseTitle: 'Discrete Mathematics',
        attendedSessions: 0,
        totalSessions: 0,
        percentage: null,
      },
    ],
    stu_002: [
      {
        userId: 'stu_002',
        courseCode: 'BUS201',
        courseTitle: 'Financial Accounting',
        attendedSessions: 6,
        totalSessions: 8,
        percentage: 75.0,
      },
      {
        userId: 'stu_002',
        courseCode: 'BUS202',
        courseTitle: 'Marketing Principles',
        attendedSessions: 10,
        totalSessions: 10,
        percentage: 100.0,
      },
      {
        userId: 'stu_002',
        courseCode: 'EC204',
        courseTitle: 'Microeconomics',
        attendedSessions: 4,
        totalSessions: 10,
        percentage: 40.0,
      },
    ],
  };

  return {
    meta: { today, tomorrow, emptyDay },
    users,
    coursesByUser,
    timetableByUser,
    attendanceByUser,
  };
}

module.exports = { buildFixtures, formatLocalDate, getRelativeDate };

import 'package:academic_student_companion/core/date_utils.dart';
import 'package:academic_student_companion/core/errors.dart';
import 'package:academic_student_companion/data/api_client.dart';
import 'package:academic_student_companion/data/embedded_mock_http_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EmbeddedMockHttpClient', () {
    test('authenticates Jathusagini and serves disjoint academic fixtures', () async {
      final api = ApiClient(
        baseUrl: 'http://embedded.local',
        httpClient: EmbeddedMockHttpClient(),
      );

      final login = await api.login(
        email: 'it24100076@gmail.com',
        password: '200377800095',
      );
      expect(login.user.userId, 'stu_001');
      expect(login.user.fullName, 'Jathusagini');

      final courses = await api.fetchCourses(login.token);
      expect(courses.map((c) => c.courseCode), ['CS101', 'CS102', 'MA105']);

      final todayIso = AppDateUtils.toIsoDate(AppDateUtils.today());
      final todayEntries = await api.fetchTimetable(login.token, todayIso);
      expect(todayEntries.length, 3);

      final emptyDayIso = AppDateUtils.toIsoDate(
        AppDateUtils.today().add(const Duration(days: 2)),
      );
      final emptyEntries = await api.fetchTimetable(login.token, emptyDayIso);
      expect(emptyEntries, isEmpty);

      final attendance = await api.fetchAttendance(login.token);
      expect(attendance.length, 3);
      expect(attendance.first.courseCode, 'CS101');
      expect(attendance.first.formattedPercentage, '80%');
      expect(attendance.last.formattedPercentage, 'No sessions yet');

      await api.logout(login.token);
      await expectLater(
        () => api.fetchCourses(login.token),
        throwsA(isA<UnauthorizedException>()),
      );
    });

    test('rejects invalid credentials with InvalidCredentialsException', () async {
      final api = ApiClient(
        baseUrl: 'http://embedded.local',
        httpClient: EmbeddedMockHttpClient(),
      );

      await expectLater(
        () => api.login(email: 'it24100076@gmail.com', password: 'wrong'),
        throwsA(isA<InvalidCredentialsException>()),
      );
    });

    test('authenticates Thanusagini with second fixture account', () async {
      final api = ApiClient(
        baseUrl: 'http://embedded.local',
        httpClient: EmbeddedMockHttpClient(),
      );

      final login = await api.login(
        email: 'it24100077@gmail.com',
        password: '200377800096',
      );
      expect(login.user.userId, 'stu_002');
      expect(login.user.fullName, 'Thanusagini');

      final courses = await api.fetchCourses(login.token);
      expect(courses.map((c) => c.courseCode), ['BUS201', 'BUS202', 'EC204']);
    });
  });
}

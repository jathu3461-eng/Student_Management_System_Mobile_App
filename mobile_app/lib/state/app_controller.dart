import 'package:flutter/foundation.dart';
import '../core/date_utils.dart';
import '../core/errors.dart';
import '../data/academic_repository.dart';
import '../models/attendance_summary.dart';
import '../models/course.dart';
import '../models/timetable_entry.dart';
import '../models/user.dart';

class ResourceState<T> {
  const ResourceState({
    this.data,
    this.isLoading = false,
    this.isRefreshing = false,
    this.isOfflineCached = false,
    this.lastUpdated,
    this.errorMessage,
    this.refreshWarning,
  });

  final T? data;
  final bool isLoading;
  final bool isRefreshing;
  final bool isOfflineCached;
  final DateTime? lastUpdated;
  final String? errorMessage;
  final String? refreshWarning;

  factory ResourceState.initial() => const ResourceState();

  ResourceState<T> copyWith({
    T? data,
    bool? isLoading,
    bool? isRefreshing,
    bool? isOfflineCached,
    DateTime? lastUpdated,
    String? errorMessage,
    bool clearError = false,
    String? refreshWarning,
    bool clearWarning = false,
  }) {
    return ResourceState<T>(
      data: data ?? this.data,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isOfflineCached: isOfflineCached ?? this.isOfflineCached,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      refreshWarning:
          clearWarning ? null : (refreshWarning ?? this.refreshWarning),
    );
  }
}

/// Central application state controller managing authentication, per-user
/// resources, search, date selection, 401 session recovery, and zero-leak logout.
class AppController extends ChangeNotifier {
  AppController({required this.repository});

  final AcademicRepository repository;

  bool _isInitializing = true;
  bool get isInitializing => _isInitializing;

  User? _currentUser;
  User? get currentUser => _currentUser;

  String? _token;
  bool get isAuthenticated => _currentUser != null && _token != null;

  bool _loginLoading = false;
  bool get loginLoading => _loginLoading;

  String? _loginError;
  String? get loginError => _loginError;

  String? _sessionBannerMessage;
  String? get sessionBannerMessage => _sessionBannerMessage;

  ResourceState<List<Course>> _coursesState = ResourceState.initial();
  ResourceState<List<Course>> get coursesState => _coursesState;

  String _courseSearchQuery = '';
  String get courseSearchQuery => _courseSearchQuery;

  DateTime _selectedDate = AppDateUtils.today();
  DateTime get selectedDate => _selectedDate;

  ResourceState<List<TimetableEntry>> _todayTimetableState =
      ResourceState.initial();
  ResourceState<List<TimetableEntry>> get todayTimetableState =>
      _todayTimetableState;

  ResourceState<List<TimetableEntry>> _timetableState = ResourceState.initial();
  ResourceState<List<TimetableEntry>> get timetableState => _timetableState;

  ResourceState<List<AttendanceSummary>> _attendanceState =
      ResourceState.initial();
  ResourceState<List<AttendanceSummary>> get attendanceState =>
      _attendanceState;

  /// Monotonically incremented on every login/logout/401 so stale async
  /// responses from a previous user can never mutate the new user's state.
  int _sessionEpoch = 0;

  List<Course> get filteredCourses {
    final all = _coursesState.data ?? const <Course>[];
    final q = _courseSearchQuery.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all.where((c) {
      return c.courseCode.toLowerCase().contains(q) ||
          c.title.toLowerCase().contains(q) ||
          c.instructor.toLowerCase().contains(q);
    }).toList();
  }

  AttendanceSummary? attendanceForCourse(String courseCode) {
    final list = _attendanceState.data;
    if (list == null) return null;
    for (final item in list) {
      if (item.courseCode == courseCode) return item;
    }
    return null;
  }

  /// Restores persisted session after app kill/relaunch and loads data
  /// (falling back to per-user cache when offline).
  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();

    final restored = await repository.restoreSession();
    if (restored != null) {
      _sessionEpoch += 1;
      _currentUser = restored.user;
      _token = restored.token;
      _isInitializing = false;
      notifyListeners();
      await loadAllDashboardData();
    } else {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _loginLoading = true;
    _loginError = null;
    _sessionBannerMessage = null;
    notifyListeners();

    try {
      final session = await repository.login(email: email, password: password);

      // Clear any residual state before attaching the new student session.
      _resetInMemoryData();
      _sessionEpoch += 1;
      _currentUser = session.user;
      _token = session.token;
      _loginLoading = false;
      notifyListeners();

      // Load fresh data for the newly authenticated student.
      await loadAllDashboardData();
      return true;
    } on AppException catch (err) {
      _loginLoading = false;
      _loginError = err.message;
      notifyListeners();
      return false;
    } catch (_) {
      _loginLoading = false;
      _loginError = 'Unexpected error while signing in. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<void> logout({String? bannerMessage}) async {
    final prevUserId = _currentUser?.userId;
    final prevToken = _token;

    // Immediately invalidate epoch and wipe in-memory state BEFORE awaiting I/O
    // so the UI transitions cleanly with zero flash of the previous user's data.
    _sessionEpoch += 1;
    _currentUser = null;
    _token = null;
    _loginError = null;
    _sessionBannerMessage = bannerMessage;
    _resetInMemoryData();
    notifyListeners();

    await repository.logout(userId: prevUserId, token: prevToken);
  }

  void setCourseSearchQuery(String query) {
    if (_courseSearchQuery == query) return;
    _courseSearchQuery = query;
    notifyListeners();
  }

  Future<void> selectDate(DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    if (AppDateUtils.isSameDay(_selectedDate, normalized)) return;
    _selectedDate = normalized;
    _timetableState = ResourceState.initial();
    notifyListeners();
    await loadTimetable(date: normalized);
  }

  Future<void> loadAllDashboardData({bool isRefresh = false}) async {
    await Future.wait([
      loadCourses(isRefresh: isRefresh),
      loadTodayTimetable(isRefresh: isRefresh),
      loadTimetable(date: _selectedDate, isRefresh: isRefresh),
      loadAttendance(isRefresh: isRefresh),
    ]);
  }

  Future<void> loadCourses({bool isRefresh = false}) async {
    final user = _currentUser;
    final token = _token;
    if (user == null || token == null) return;
    final epoch = _sessionEpoch;

    _coursesState = _coursesState.copyWith(
      isLoading: !isRefresh && _coursesState.data == null,
      isRefreshing: isRefresh,
      clearError: true,
      clearWarning: true,
    );
    notifyListeners();

    try {
      final res =
          await repository.getCourses(userId: user.userId, token: token);
      if (epoch != _sessionEpoch) return;
      _coursesState = ResourceState(
        data: res.data,
        isOfflineCached: res.isFromCache,
        lastUpdated: res.lastUpdated,
        refreshWarning: res.refreshWarning,
      );
      notifyListeners();
    } on UnauthorizedException catch (err) {
      if (epoch != _sessionEpoch) return;
      await _handleUnauthorized(err.message);
    } on AppException catch (err) {
      if (epoch != _sessionEpoch) return;
      _coursesState = _coursesState.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage: _coursesState.data == null ? err.message : null,
        refreshWarning: _coursesState.data != null ? err.message : null,
      );
      notifyListeners();
    }
  }

  Future<void> loadTodayTimetable({bool isRefresh = false}) async {
    final user = _currentUser;
    final token = _token;
    if (user == null || token == null) return;
    final epoch = _sessionEpoch;
    final todayIso = AppDateUtils.toIsoDate(AppDateUtils.today());

    _todayTimetableState = _todayTimetableState.copyWith(
      isLoading: !isRefresh && _todayTimetableState.data == null,
      isRefreshing: isRefresh,
      clearError: true,
      clearWarning: true,
    );
    notifyListeners();

    try {
      final res = await repository.getTimetable(
        userId: user.userId,
        token: token,
        dateIso: todayIso,
      );
      if (epoch != _sessionEpoch) return;
      _todayTimetableState = ResourceState(
        data: res.data,
        isOfflineCached: res.isFromCache,
        lastUpdated: res.lastUpdated,
        refreshWarning: res.refreshWarning,
      );
      if (AppDateUtils.isSameDay(_selectedDate, AppDateUtils.today())) {
        _timetableState = _todayTimetableState;
      }
      notifyListeners();
    } on UnauthorizedException catch (err) {
      if (epoch != _sessionEpoch) return;
      await _handleUnauthorized(err.message);
    } on AppException catch (err) {
      if (epoch != _sessionEpoch) return;
      _todayTimetableState = _todayTimetableState.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage: _todayTimetableState.data == null ? err.message : null,
        refreshWarning: _todayTimetableState.data != null ? err.message : null,
      );
      notifyListeners();
    }
  }

  Future<void> loadTimetable({
    DateTime? date,
    bool isRefresh = false,
  }) async {
    final user = _currentUser;
    final token = _token;
    if (user == null || token == null) return;
    final epoch = _sessionEpoch;
    final targetDate = date ?? _selectedDate;
    final dateIso = AppDateUtils.toIsoDate(targetDate);

    _timetableState = _timetableState.copyWith(
      isLoading: !isRefresh && _timetableState.data == null,
      isRefreshing: isRefresh,
      clearError: true,
      clearWarning: true,
    );
    notifyListeners();

    try {
      final res = await repository.getTimetable(
        userId: user.userId,
        token: token,
        dateIso: dateIso,
      );
      if (epoch != _sessionEpoch) return;
      if (!AppDateUtils.isSameDay(_selectedDate, targetDate)) return;

      _timetableState = ResourceState(
        data: res.data,
        isOfflineCached: res.isFromCache,
        lastUpdated: res.lastUpdated,
        refreshWarning: res.refreshWarning,
      );
      if (AppDateUtils.isSameDay(targetDate, AppDateUtils.today())) {
        _todayTimetableState = _timetableState;
      }
      notifyListeners();
    } on UnauthorizedException catch (err) {
      if (epoch != _sessionEpoch) return;
      await _handleUnauthorized(err.message);
    } on AppException catch (err) {
      if (epoch != _sessionEpoch) return;
      if (!AppDateUtils.isSameDay(_selectedDate, targetDate)) return;
      _timetableState = _timetableState.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage: _timetableState.data == null ? err.message : null,
        refreshWarning: _timetableState.data != null ? err.message : null,
      );
      notifyListeners();
    }
  }

  Future<void> loadAttendance({bool isRefresh = false}) async {
    final user = _currentUser;
    final token = _token;
    if (user == null || token == null) return;
    final epoch = _sessionEpoch;

    _attendanceState = _attendanceState.copyWith(
      isLoading: !isRefresh && _attendanceState.data == null,
      isRefreshing: isRefresh,
      clearError: true,
      clearWarning: true,
    );
    notifyListeners();

    try {
      final res =
          await repository.getAttendance(userId: user.userId, token: token);
      if (epoch != _sessionEpoch) return;
      _attendanceState = ResourceState(
        data: res.data,
        isOfflineCached: res.isFromCache,
        lastUpdated: res.lastUpdated,
        refreshWarning: res.refreshWarning,
      );
      notifyListeners();
    } on UnauthorizedException catch (err) {
      if (epoch != _sessionEpoch) return;
      await _handleUnauthorized(err.message);
    } on AppException catch (err) {
      if (epoch != _sessionEpoch) return;
      _attendanceState = _attendanceState.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage: _attendanceState.data == null ? err.message : null,
        refreshWarning: _attendanceState.data != null ? err.message : null,
      );
      notifyListeners();
    }
  }

  Future<void> _handleUnauthorized(String message) async {
    await logout(bannerMessage: message);
  }

  void _resetInMemoryData() {
    _coursesState = ResourceState.initial();
    _courseSearchQuery = '';
    _selectedDate = AppDateUtils.today();
    _todayTimetableState = ResourceState.initial();
    _timetableState = ResourceState.initial();
    _attendanceState = ResourceState.initial();
  }
}

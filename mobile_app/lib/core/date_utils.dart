/// Date and timestamp formatting helpers with zero external locale dependency.
class AppDateUtils {
  static const _months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const _weekdays = <String>[
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  /// Formats a DateTime as `YYYY-MM-DD` in local time.
  static String toIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Returns local today at midnight.
  static DateTime today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Formats e.g. `Mon, 14 Dec 2026`.
  static String toFriendlyDate(DateTime date) {
    final wd = _weekdays[date.weekday - 1];
    final mon = _months[date.month - 1];
    return '$wd, ${date.day} $mon ${date.year}';
  }

  /// Formats an ISO-8601 timestamp into local `14 Dec, 09:30`.
  static String toFriendlyTimestamp(DateTime utcOrLocal) {
    final local = utcOrLocal.toLocal();
    final mon = _months[local.month - 1];
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day} $mon, $hh:$mm';
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

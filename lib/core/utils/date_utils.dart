
enum ReportPeriod { today, week, month, all }

class AppDateUtils {
  static String get startOfToday => _format(DateTime.now().copyWith(hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0));
  static String get endOfToday => _format(DateTime.now().copyWith(hour: 23, minute: 59, second: 59, millisecond: 999, microsecond: 999));

  static String get startOfThisWeek {
    final now = DateTime.now();
    // Assuming week starts on Monday, or maybe just go back 7 days for "This Week"
    final start = now.subtract(Duration(days: now.weekday - 1)).copyWith(hour: 0, minute: 0, second: 0);
    return _format(start);
  }

  static String get startOfThisMonth {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    return _format(start);
  }

  static String _format(DateTime dt) => dt.toIso8601String();

  static (String? start, String? end) getRange(ReportPeriod period) {
    switch (period) {
      case ReportPeriod.today:
        return (startOfToday, endOfToday);
      case ReportPeriod.week:
        return (startOfThisWeek, endOfToday);
      case ReportPeriod.month:
        return (startOfThisMonth, endOfToday);
      case ReportPeriod.all:
        return (null, null);
    }
  }
}

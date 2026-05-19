
enum ReportPeriod { today, week, month, all }

class AppDateUtils {
  // ─── All dates stored in DB use 'yyyy-MM-dd' format ───────────────────────
  static String _dateOnly(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  static String get startOfToday => _dateOnly(DateTime.now());
  static String get endOfToday   => _dateOnly(DateTime.now());

  static String get startOfThisWeek {
    final now = DateTime.now();
    final start = now.subtract(Duration(days: now.weekday - 1));
    return _dateOnly(start);
  }

  static String get endOfThisWeek {
    final now = DateTime.now();
    final end = now.add(Duration(days: 7 - now.weekday));
    return _dateOnly(end);
  }

  static String get startOfThisMonth {
    final now = DateTime.now();
    return _dateOnly(DateTime(now.year, now.month, 1));
  }

  static (String? start, String? end) getRange(ReportPeriod period) {
    switch (period) {
      case ReportPeriod.today:
        return (startOfToday, endOfToday);
      case ReportPeriod.week:
        return (startOfThisWeek, endOfThisWeek);
      case ReportPeriod.month:
        return (startOfThisMonth, endOfToday);
      case ReportPeriod.all:
        return (null, null);
    }
  }
}

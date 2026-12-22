/// Small date helpers. All "days" in the app are local calendar days without
/// a time part, stored as `yyyy-MM-dd` strings.
class AppDates {
  AppDates._();

  static const weekdayShort = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const weekdayMedium = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const weekdayLong = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime today() => dateOnly(DateTime.now());

  /// Adds calendar days (safe across daylight-saving changes).
  static DateTime addDays(DateTime d, int days) =>
      DateTime(d.year, d.month, d.day + days);

  /// Monday of the week containing [d].
  static DateTime startOfWeek(DateTime d) => addDays(dateOnly(d), -(d.weekday - 1));

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String two(int n) => n.toString().padLeft(2, '0');

  static String key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';

  static DateTime parseKey(String s) {
    final p = s.split('-');
    return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  /// "Wednesday, 11 November 2026"
  static String longDate(DateTime d) =>
      '${weekdayLong[d.weekday - 1]}, ${d.day} ${monthNames[d.month - 1]} ${d.year}';

  /// "Mon, 28 Dec 2026"
  static String mediumDate(DateTime d) =>
      '${weekdayMedium[d.weekday - 1]}, ${shortDate(d)}';

  static int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  /// 1 -> "1st", 20 -> "20th", 23 -> "23rd"
  static String ordinal(int n) {
    if (n >= 11 && n <= 13) return '${n}th';
    return switch (n % 10) { 1 => '${n}st', 2 => '${n}nd', 3 => '${n}rd', _ => '${n}th' };
  }

  /// "11 Nov 2026"
  static String shortDate(DateTime d) =>
      '${d.day} ${monthNames[d.month - 1].substring(0, 3)} ${d.year}';

  /// "9–15 NOV"
  static String weekRange(DateTime monday) {
    final sunday = addDays(monday, 6);
    final m1 = monthNames[monday.month - 1].substring(0, 3).toUpperCase();
    final m2 = monthNames[sunday.month - 1].substring(0, 3).toUpperCase();
    return monday.month == sunday.month
        ? '${monday.day}–${sunday.day} $m2'
        : '${monday.day} $m1 – ${sunday.day} $m2';
  }

  /// "20:00" -> "8:00 PM"
  static String formatTime(String hhmm) {
    final parts = hhmm.split(':');
    final h = int.parse(parts[0]);
    final m = int.parse(parts[1]);
    final period = h >= 12 ? 'PM' : 'AM';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${two(m)} $period';
  }

  static String timeKey(int hour, int minute) => '${two(hour)}:${two(minute)}';
}

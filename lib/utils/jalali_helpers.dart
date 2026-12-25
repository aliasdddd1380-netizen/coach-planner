import 'package:shamsi_date/shamsi_date.dart';

enum SchedulePattern { even, odd, custom }

class JalaliHelpers {
  const JalaliHelpers._();

  static const List<String> monthsFa = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];

  static const List<String> gregMonthsFa = [
    'ژانویه', 'فوریه', 'مارس', 'آوریل', 'مه', 'ژوئن',
    'ژوئیه', 'اوت', 'سپتامبر', 'اکتبر', 'نوامبر', 'دسامبر',
  ];

  /// اندیس هفته ایرانی: 0 = شنبه ... 6 = جمعه
  static const List<String> weekdaysFa = [
    'شنبه', 'یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه',
  ];

  static const List<String> weekdaysShort = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

  /// تعطیلات رسمی ثابت خورشیدی ایران
  static const Map<String, String> officialSolarHolidays = {
    '1-1': 'عید نوروز',
    '1-2': 'عید نوروز',
    '1-3': 'عید نوروز',
    '1-4': 'عید نوروز',
    '1-12': 'روز جمهوری اسلامی ایران',
    '1-13': 'روز طبیعت (سیزده‌بدر)',
    '3-14': 'رحلت امام خمینی',
    '3-15': 'قیام ۱۵ خرداد',
    '11-22': 'پیروزی انقلاب اسلامی',
    '12-29': 'روز ملی شدن صنعت نفت',
  };

  static const List<String> _faDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

  static String toFa(Object value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (final ch in s.split('')) {
      final code = ch.codeUnitAt(0);
      if (code >= 48 && code <= 57) {
        buf.write(_faDigits[code - 48]);
      } else {
        buf.write(ch);
      }
    }
    return buf.toString();
  }

  /// در پکیج shamsi_date مقدار weekDay برای شنبه 1 و برای جمعه 7 است.
  /// خروجی این متد: 0 = شنبه ... 6 = جمعه
  static int iranianWeekdayIndex(Jalali date) => date.weekDay - 1;

  static String toKey(Jalali date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  static Jalali parseKey(String key) {
    final parts = key.split('-').map(int.parse).toList();
    return Jalali(parts[0], parts[1], parts[2]);
  }

  static String formatFull(Jalali date) {
    final w = weekdaysFa[iranianWeekdayIndex(date)];
    final m = monthsFa[date.month - 1];
    return '$w ${toFa(date.day)} $m ${toFa(date.year)}';
  }

  static String formatMonthYear(Jalali date) {
    return '${monthsFa[date.month - 1]} ${toFa(date.year)}';
  }

  static String formatGregorianSub(Jalali date) {
    final g = date.toGregorian();
    return '${toFa(g.day)} ${gregMonthsFa[g.month - 1]} ${toFa(g.year)}';
  }

  static String formatGregorianMonthRange(int jy, int jm) {
    final first = Jalali(jy, jm, 1).toGregorian();
    final len = Jalali(jy, jm, 1).monthLength;
    final last = Jalali(jy, jm, len).toGregorian();
    if (first.month == last.month) {
      return '${gregMonthsFa[first.month - 1]} ${toFa(first.year)}';
    }
    return '${gregMonthsFa[first.month - 1]} - ${gregMonthsFa[last.month - 1]} ${toFa(last.year)}';
  }

  static String? getOfficialHoliday(Jalali date) {
    return officialSolarHolidays['${date.month}-${date.day}'];
  }

  static bool isHolidayOrFriday(Jalali date, Map<String, String> customHolidays) {
    return date.weekDay == 7 ||
        getOfficialHoliday(date) != null ||
        customHolidays.containsKey(toKey(date));
  }

  /// تولید فهرست تاریخ‌های منطبق در یک بازه شمسی
  /// روزهای زوج: شنبه(0)، دوشنبه(2)، چهارشنبه(4)
  /// روزهای فرد: یکشنبه(1)، سه‌شنبه(3)، پنجشنبه(5)
  static List<Jalali> matchingDatesInRange({
    required Jalali start,
    required Jalali end,
    required SchedulePattern pattern,
    required Set<int> customWeekdays,
    required bool skipHolidays,
    required Map<String, String> customHolidays,
  }) {
    if (start.compareTo(end) > 0) return const [];
    final Set<int> target = switch (pattern) {
      SchedulePattern.even => {0, 2, 4},
      SchedulePattern.odd => {1, 3, 5},
      SchedulePattern.custom => customWeekdays,
    };
    if (target.isEmpty) return const [];

    final List<Jalali> out = [];
    Jalali cur = start;
    int guard = 0;
    while (cur.compareTo(end) <= 0 && guard < 1500) {
      guard++;
      final wi = iranianWeekdayIndex(cur);
      if (target.contains(wi)) {
        if (!skipHolidays || !isHolidayOrFriday(cur, customHolidays)) {
          out.add(cur);
        }
      }
      cur = cur.addDays(1);
    }
    return out;
  }
}

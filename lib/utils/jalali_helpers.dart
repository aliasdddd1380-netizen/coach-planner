import 'package:shamsi_date/shamsi_date.dart';

enum SchedulePattern { even, odd, custom }

class JalaliHelpers {
  const JalaliHelpers._();

  /// #29 Pre-loaded list of Coach Ali Asadi's 18 confirmed gym equipment items
  static const List<String> gymEquipmentList = [
    'دمبل',
    'پلیت',
    'کتل‌بل',
    'هالتر',
    'بنچ پرس',
    'بنچ',
    'میله دیپ',
    'بتل‌روپ',
    'تی‌آرایکس',
    'کش پیلاتس',
    'کش مینی‌لوپ',
    'طناب',
    'میله بارفیکس',
    'پاورباند سالم',
    'باکس پرش',
    'حلقه چابکی',
    'لدر',
    'مانع یا کنز',
  ];

  static const List<String> monthsFa = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];

  static const List<String> gregMonthsFa = [
    'ژانویه', 'فوریه', 'مارس', 'آوریل', 'مه', 'ژوئن',
    'ژوئیه', 'اوت', 'سپتامبر', 'اکتبر', 'نوامبر', 'دسامبر',
  ];

  static const List<String> weekdaysFa = [
    'شنبه', 'یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه',
  ];

  static const List<String> weekdaysShort = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];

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

  /// #33 بسته پیش‌فرض تعطیلات قمری ایران (۱۴۰۴ تا ۱۴۰۶) — تقریبی و قابل ویرایش (±۱ روز بسته به رؤیت هلال)
  static const Map<String, String> lunarHolidayPresets1404to1406 = {
    // 1404 (نمونه اصلی)
    '1404-01-11': 'عید سعید فطر (تقریبی)',
    '1404-01-12': 'تعطیلی عید فطر (تقریبی)',
    '1404-03-16': 'عید سعید قربان (تقریبی)',
    '1404-03-24': 'عید سعید غدیر خم (تقریبی)',
    '1404-04-14': 'تاسوعای حسینی (تقریبی)',
    '1404-04-15': 'عاشورای حسینی (تقریبی)',
    '1404-05-23': 'اربعین حسینی (تقریبی)',
    '1404-06-01': 'رحلت پیامبر / شهادت امام حسن (تقریبی)',
    '1404-06-03': 'شهادت امام رضا (تقریبی)',
    '1404-06-19': 'میلاد پیامبر / امام صادق (تقریبی)',
    '1404-10-13': 'ولادت حضرت علی (تقریبی)',
    '1404-10-27': 'مبعث پیامبر (تقریبی)',
    '1404-11-15': 'نیمه شعبان (تقریبی)',
    '1404-12-20': 'شهادت حضرت علی (تقریبی)',
    // 1405 (تقریبی)
    '1405-01-01': 'عید سعید فطر (تقریبی)',
    '1405-03-06': 'عید سعید قربان (تقریبی)',
    '1405-03-14': 'عید سعید غدیر خم (تقریبی)',
    '1405-04-03': 'تاسوعای حسینی (تقریبی)',
    '1405-04-04': 'عاشورای حسینی (تقریبی)',
    '1405-05-12': 'اربعین حسینی (تقریبی)',
    '1405-05-20': 'رحلت پیامبر (تقریبی)',
    '1405-06-08': 'میلاد پیامبر / امام صادق (تقریبی)',
    '1405-10-02': 'ولادت حضرت علی (تقریبی)',
    '1405-10-16': 'مبعث پیامبر (تقریبی)',
    '1405-11-04': 'نیمه شعبان (تقریبی)',
    // 1406 (تقریبی)
    '1406-02-26': 'عید سعید قربان (تقریبی)',
    '1406-03-04': 'عید سعید غدیر خم (تقریبی)',
    '1406-03-23': 'تاسوعای حسینی (تقریبی)',
    '1406-03-24': 'عاشورای حسینی (تقریبی)',
    '1406-05-01': 'اربعین حسینی (تقریبی)',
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

  static int iranianWeekdayIndex(Jalali date) => date.weekDay - 1;

  static String toKey(Jalali date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  static Jalali parseKey(String key) {
    final raw = key.split('-');
    if (raw.length != 3) return Jalali.now();
    final y = int.tryParse(raw[0]);
    final m = int.tryParse(raw[1]);
    final d = int.tryParse(raw[2]);
    if (y == null || m == null || d == null || m < 1 || m > 12 || d < 1 || d > 31) {
      return Jalali.now();
    }
    try {
      return Jalali(y, m, d);
    } catch (_) {
      return Jalali.now();
    }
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

  /// #41 Equipment Swap List (حرکات جایگزین در صورت شلوغی یا نبود وسیله)
  static const Map<String, List<String>> equipmentSwaps = {
    'دمبل': ['کتل‌بل', 'پلیت', 'پاورباند'],
    'هالتر': ['دمبل جفتی', 'کتل‌بل', 'اسکوات وزن بدن'],
    'کتل‌بل': ['دمبل', 'پلیت', 'اسکوات جامپ'],
    'بنچ پرس': ['شنا روی زمین', 'پرس دمبل روی زمین', 'دیپ'],
    'بنچ': ['باکس پرش', 'اجرای ایستاده', 'تشک'],
    'میله دیپ': ['دیپ روی باکس/بنچ', 'شنا الماسی'],
    'بتل‌روپ': ['طناب', 'جامپینگ جک', 'اسپرینت درجا'],
    'تی‌آرایکس': ['پاورباند', 'شنا شیب‌دار', 'رویینگ با دمبل'],
    'میله بارفیکس': ['لت با پاورباند', 'پول‌اور با دمبل', 'رویینگ معکوس با TRX'],
    'پاورباند سالم': ['کش پیلاتس', 'تی‌آرایکس', 'کش مینی‌لوپ'],
    'باکس پرش': ['برپی', 'استپ آپ روی بنچ', 'پرش عمودی درجا'],
    'لدر': ['حلقه چابکی', 'مانع یا کنز', 'الگوی خطی روی زمین'],
    'طناب': ['پوگو جامپ درجا', 'های نی', 'جامپینگ جک'],
  };

  /// #49 Ready-to-Share Birthday & End-of-Month Thank-You Templates
  static String birthdayTemplate(String name) =>
      'تولدت مبارک $name عزیز 🎉\nبرای تو سالی پر از سلامتی، قدرت، انگیزه و پیشرفت در تمرین آرزو دارم!\n— مربی علی اسدی';

  static String endOfMonthTemplate(String name, String monthName) =>
      '$name عزیز، از نظم و تلاش عالی تو در ماه $monthName ممنونم 💪\nادامه همین مسیر، بهترین نتایج را برایت می‌سازد. منتظر دیدنت در ماه جدید هستم!\n— مربی علی اسدی';

  static String missedMotivationTemplate(String name) =>
      'سلام $name عزیز، جایت در ۲ جلسه اخیر خالی بود!\nامیدوارم همه‌چیز عالی باشه؛ هر زمان آماده بودی، با قدرت برگرد به تمرین 💪\n— مربی علی اسدی';
}

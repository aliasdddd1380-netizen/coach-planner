import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/class_session.dart';
import '../models/coach_class.dart';
import '../models/pr_record.dart';
import '../utils/jalali_helpers.dart';

/// #40 تولید گزارش ماهانه قابل‌چاپ و ذخیره PDF از طریق مرورگر گوشی (HTML راست‌به‌چپ تمیز)
class ReportService {
  ReportService._();

  static String _esc(Object? value) {
    return (value ?? '')
        .toString()
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }


  static Future<File> generateMonthlyHtmlReport({
    required int year,
    required int month,
    required List<ClassSession> sessions,
    required List<CoachClass> classes,
    required Map<String, int> styleBreakdown,
    required List<PrRecord> prRecords,
  }) async {
    final prefix = '$year-${month.toString().padLeft(2, '0')}-';
    final monthSessions = sessions.where((s) => s.dateKey.startsWith(prefix)).toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
    final completedCount = monthSessions.where((s) => s.completed).length;
    final monthName = JalaliHelpers.monthsFa[month - 1];

    String className(String id) {
      for (final c in classes) {
        if (c.id == id) return c.name;
      }
      return 'کلاس';
    }

    final rows = monthSessions.map((s) {
      final status = s.completed ? 'انجام شد ✓' : 'در انتظار';
      return '''
        <tr>
          <td>${_esc(JalaliHelpers.toFa(s.dateKey))}</td>
          <td>${_esc(className(s.classId))}</td>
          <td>$status</td>
          <td>${s.totalPostersCount > 0 ? '${JalaliHelpers.toFa(s.totalPostersCount)} پوستر' : '—'}</td>
          <td>${s.postNote.isEmpty ? '—' : _esc(s.postNote)}</td>
        </tr>
      ''';
    }).join('\n');

    final styleRows = styleBreakdown.entries
        .map((e) => '<div class="pill">${_esc(e.key)}: <strong>${_esc(JalaliHelpers.toFa(e.value))}</strong></div>')
        .join('\n');

    final prRows = prRecords
        .where((r) => r.dateKey.startsWith(prefix))
        .map((r) => '<li><strong>${_esc(r.metric)}</strong>: ${_esc(JalaliHelpers.toFa(r.value))} ${_esc(r.unit)} (${_esc(JalaliHelpers.toFa(r.dateKey))})</li>')
        .join('\n');

    final html = '''<!DOCTYPE html>
<html lang="fa" dir="rtl">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1.0" />
<title>گزارش ماهانه $monthName ${JalaliHelpers.toFa(year)} | مربی علی اسدی</title>
<style>
  body { font-family: 'Vazirmatn', Tahoma, sans-serif; background:#f8fafc; color:#0f172a; margin:0; padding:24px; line-height:1.6; }
  .sheet { max-width:820px; margin:0 auto; background:#fff; border:1px solid #e2e8f0; border-radius:16px; padding:24px; }
  h1 { margin:0 0 4px; font-size:22px; color:#0f172a; }
  .sub { color:#475569; font-size:13px; margin-bottom:18px; }
  .kpis { display:flex; gap:12px; flex-wrap:wrap; margin-bottom:18px; }
  .kpi { flex:1; min-width:140px; background:#f1f5f9; border-radius:12px; padding:12px; text-align:center; }
  .kpi strong { display:block; font-size:22px; color:#4f46e5; }
  .pills { display:flex; flex-wrap:wrap; gap:8px; margin-bottom:18px; }
  .pill { background:#eef2ff; color:#3730a3; padding:6px 12px; border-radius:999px; font-size:12.5px; }
  table { width:100%; border-collapse:collapse; font-size:12.5px; margin-top:10px; }
  th, td { border:1px solid #cbd5e1; padding:8px; text-align:right; }
  th { background:#0f172a; color:#fff; }
  @media print { body { background:#fff; padding:0; } .sheet { border:none; } }
</style>
</head>
<body>
  <div class="sheet">
    <h1>گزارش ماهانه مربی علی اسدی</h1>
    <div class="sub">$monthName ${JalaliHelpers.toFa(year)} — قابل چاپ و ذخیره به‌عنوان PDF از مرورگر</div>
    <div class="kpis">
      <div class="kpi"><strong>${JalaliHelpers.toFa(monthSessions.length)}</strong>کل جلسات ماه</div>
      <div class="kpi"><strong>${JalaliHelpers.toFa(completedCount)}</strong>جلسات انجام‌شده</div>
      <div class="kpi"><strong>${JalaliHelpers.toFa(prRecords.where((r) => r.dateKey.startsWith(prefix)).length)}</strong>رکورد ثبت‌شده</div>
    </div>
    <div class="pills">$styleRows</div>
    <h3>فهرست جلسات</h3>
    <table>
      <thead><tr><th>تاریخ</th><th>کلاس</th><th>وضعیت</th><th>پوسترها</th><th>یادداشت</th></tr></thead>
      <tbody>${rows.isEmpty ? '<tr><td colspan="5">جلسه‌ای ثبت نشده است</td></tr>' : rows}</tbody>
    </table>
    ${prRows.isEmpty ? '' : '<h3>رکوردهای ثبت‌شده</h3><ul>$prRows</ul>'}
  </div>
</body>
</html>''';

    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'report_${year}_${month}_ali_asadi.html'));
    await file.writeAsString(html);
    return file;
  }
}

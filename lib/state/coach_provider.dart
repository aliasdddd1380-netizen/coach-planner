import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:uuid/uuid.dart';

import '../models/class_session.dart';
import '../models/coach_class.dart';
import '../models/coach_extras.dart';
import '../models/discipline.dart';
import '../models/pr_record.dart';
import '../models/training_pack.dart';
import '../models/tuition_record.dart';
import '../models/week_template.dart';
import '../models/workout_poster.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';

class SearchHit {
  final String category; // class | poster | session | pr | tuition | note
  final String title;
  final String subtitle;
  final String? dateKey;

  const SearchHit({
    required this.category,
    required this.title,
    required this.subtitle,
    this.dateKey,
  });
}

class CoachProvider extends ChangeNotifier {
  final _db = DatabaseService.instance;
  final _notif = NotificationService.instance;
  final _uuid = const Uuid();

  bool isLoading = true;

  Jalali visibleMonth = Jalali.now();
  Jalali selectedDate = Jalali.now();

  List<Discipline> disciplines = [];
  List<CoachClass> classes = [];
  List<ClassSession> sessions = [];
  List<WorkoutPoster> posters = [];
  List<TrainingPack> trainingPacks = [];
  List<WeekTemplate> weekTemplates = [];
  List<PrRecord> prRecords = [];
  List<TuitionRecord> tuitionRecords = [];
  List<MemberProfile> memberProfiles = [];
  List<EquipmentItem> equipmentInventory = [];
  List<ProgramChangeLog> changeLogs = [];
  Map<String, String> customHolidays = {};
  DateTime? lastBackupAt;
  List<LocalBackupInfo> localBackups = [];
  bool isBackupBusy = false;

  // v3.0 UI & Security Preferences
  bool amoledMode = false; // #21
  bool weekStripMode = false; // #23
  bool oneHandMode = false; // #56
  int deloadEveryWeeks = 5; // #42
  String shiftFilter = 'all'; // #58 all | morning | evening
  bool showArchivedPosters = false; // #35
  String? _pinHash; // #38
  bool isLocked = false; // #38

  // Database filters
  String filterDisciplineId = 'all';
  String filterSubstyle = 'all';
  String filterAgeGroup = 'all';
  String filterDifficulty = 'all';
  String filterSearch = '';

  String get selectedDateKey => JalaliHelpers.toKey(selectedDate);

  bool get hasPin => _pinHash != null && _pinHash!.isNotEmpty;

  bool get isBackupOverdue {
    if (lastBackupAt == null) return true;
    return DateTime.now().difference(lastBackupAt!).inDays >= 7;
  }

  int get daysSinceLastBackup {
    if (lastBackupAt == null) return -1;
    return DateTime.now().difference(lastBackupAt!).inDays;
  }

  int get activePostersCount => posters.where((p) => !p.isArchived).length;
  int get archivedPostersCount => posters.where((p) => p.isArchived).length;

  int get overdueTuitionCount {
    final todayKey = JalaliHelpers.toKey(Jalali.now());
    return tuitionRecords
        .where((t) => !t.isPaid && (t.dueDateKey.isEmpty || t.dueDateKey.compareTo(todayKey) < 0))
        .length;
  }

  Future<void> loadAll() async {
    isLoading = true;
    notifyListeners();
    disciplines = await _db.loadDisciplines();
    classes = await _db.loadClasses();
    sessions = await _db.loadSessions();
    posters = await _db.loadPosters();
    trainingPacks = await _db.loadTrainingPacks();
    weekTemplates = await _db.loadWeekTemplates();
    prRecords = await _db.loadPrRecords();
    tuitionRecords = await _db.loadTuitionRecords();
    memberProfiles = await _db.loadMemberProfiles();
    equipmentInventory = await _db.loadEquipmentInventory();
    changeLogs = await _db.loadProgramChangeLogs();
    customHolidays = await _db.loadCustomHolidays();
    final backupRaw = await _db.getMeta('last_backup_at');
    lastBackupAt = backupRaw != null ? DateTime.tryParse(backupRaw) : null;
    localBackups = await _db.listLocalBackups();
    amoledMode = (await _db.getMeta('amoled_mode')) == '1';
    weekStripMode = (await _db.getMeta('week_strip_mode')) == '1';
    oneHandMode = (await _db.getMeta('one_hand_mode')) == '1';
    deloadEveryWeeks = int.tryParse((await _db.getMeta('deload_weeks')) ?? '5') ?? 5;
    _pinHash = await _db.getMeta('app_pin_hash');
    isLocked = hasPin;
    await exportTodayWidgetSnapshot();
    isLoading = false;
    notifyListeners();
  }

  // ---- #21 AMOLED & #23 Week Strip Toggles ----
  Future<void> setAmoledMode(bool enabled) async {
    amoledMode = enabled;
    await _db.setMeta('amoled_mode', enabled ? '1' : '0');
    notifyListeners();
  }

  Future<void> setWeekStripMode(bool enabled) async {
    weekStripMode = enabled;
    await _db.setMeta('week_strip_mode', enabled ? '1' : '0');
    notifyListeners();
  }

  void setShowArchivedPosters(bool show) {
    showArchivedPosters = show;
    notifyListeners();
  }

  // ---- #38 Pure-Dart Salted PIN Hash Lock ----
  String _hashPin(String pin) {
    const salt = 'ali_asadi_flowline_v3_salt_';
    final bytes = utf8.encode('$salt$pin');
    int hash = 0x811c9dc5;
    for (final b in bytes) {
      hash ^= b;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    int hash2 = 5381;
    for (final b in bytes.reversed) {
      hash2 = ((hash2 << 5) + hash2 + b) & 0xFFFFFFFF;
    }
    return '${hash.toRadixString(16).padLeft(8, '0')}_${hash2.toRadixString(16).padLeft(8, '0')}';
  }

  Future<void> setPin(String pin) async {
    _pinHash = _hashPin(pin);
    await _db.setMeta('app_pin_hash', _pinHash!);
    isLocked = false;
    notifyListeners();
  }

  bool verifyPin(String pin) {
    if (!hasPin) return true;
    final ok = _hashPin(pin) == _pinHash;
    if (ok) {
      isLocked = false;
      notifyListeners();
    }
    return ok;
  }

  Future<void> clearPin() async {
    _pinHash = null;
    isLocked = false;
    await _db.removeMeta('app_pin_hash');
    notifyListeners();
  }

  void lockApp() {
    if (hasPin) {
      isLocked = true;
      notifyListeners();
    }
  }

  // ---- Flowline Mood & Glow Color Logic ----
  DayMood moodForDate(Jalali date) {
    final key = JalaliHelpers.toKey(date);
    if (JalaliHelpers.isHolidayOrFriday(date, customHolidays)) {
      return DayMood.rest;
    }
    final daySessions = sessionsForKey(key);
    if (daySessions.length >= 2) {
      return DayMood.peak;
    }
    return DayMood.coaching;
  }

  DayMood get currentMood => moodForDate(selectedDate);

  /// #22 Custom ambient glow color derived from first scheduled class on selected date
  Color get currentCustomGlowColor {
    final daySessions = sessionsForKey(selectedDateKey);
    if (daySessions.isNotEmpty) {
      final cls = findClass(daySessions.first.classId);
      if (cls != null && cls.glowColorKey.isNotEmpty) {
        return FlowlinePalette.colorForKey(cls.glowColorKey);
      }
    }
    return FlowlinePalette.accentForMood(currentMood);
  }

  /// #27 Fatigue / Repetition Balance Warning: 3 consecutive scheduled days with high intensity or identical style
  bool hasConsecutiveFatigue(String dateKey) {
    final target = JalaliHelpers.parseKey(dateKey);
    final dayStyles = <Set<String>>[];
    int activeDays = 0;
    for (int offset = -2; offset <= 0; offset++) {
      final d = target.addDays(offset);
      final key = JalaliHelpers.toKey(d);
      final list = sessionsForKey(key);
      if (list.isEmpty) {
        dayStyles.add({});
        continue;
      }
      activeDays++;
      final styles = <String>{};
      for (final s in list) {
        for (final ids in s.groupPosters.values) {
          for (final pid in ids) {
            final p = findPoster(pid);
            if (p != null && p.substyle.isNotEmpty) {
              styles.add(p.substyle);
            }
            if (p != null && (p.difficulty == 'پیشرفته' || p.difficulty == 'سخت')) {
              styles.add('__HIGH__');
            }
          }
        }
      }
      dayStyles.add(styles);
    }
    if (activeDays < 3) return false;
    final common = dayStyles[0].intersection(dayStyles[1]).intersection(dayStyles[2]);
    return common.isNotEmpty || dayStyles.every((s) => s.contains('__HIGH__'));
  }

  /// برمی‌گرداند چه نوع بازه‌ای (زوج/فرد/ترکیبی) روی یک تاریخ اعمال شده است
  String? rangeTypeForDate(String dateKey) {
    for (final s in sessions) {
      if (s.dateKey == dateKey && s.rangeType != null && s.rangeType!.isNotEmpty) {
        return s.rangeType;
      }
    }
    return null;
  }

  /// رنگ نقاط سبک تمرینی برای نمایش مستقیم روی سلول‌های تقویم (#15)
  List<Color> styleColorsForDate(String dateKey) {
    final colors = <Color>{};
    for (final s in sessionsForKey(dateKey)) {
      final cls = findClass(s.classId);
      if (cls != null) {
        colors.add(FlowlinePalette.colorForKey(cls.glowColorKey));
      }
      for (final ids in s.groupPosters.values) {
        for (final pid in ids) {
          final p = findPoster(pid);
          if (p == null) continue;
          colors.add(colorForSubstyle(p.substyle));
          if (colors.length >= 4) return colors.toList();
        }
      }
    }
    return colors.toList();
  }

  static Color colorForSubstyle(String substyle) {
    final lower = substyle.toLowerCase();
    if (lower.contains('قدرت') || lower.contains('strength') || lower.contains('بالاتنه') || lower.contains('پایین')) {
      return const Color(0xFF7C69FF);
    }
    if (lower.contains('هوازی') || lower.contains('hiit') || lower.contains('استقامت') || lower.contains('aerobic')) {
      return const Color(0xFF38BDF8);
    }
    if (lower.contains('فانکشنال') || lower.contains('مداری') || lower.contains('functional') || lower.contains('چابکی')) {
      return const Color(0xFFF59E0B);
    }
    if (lower.contains('موبیلیتی') || lower.contains('کشش') || lower.contains('انعطاف') || lower.contains('پیلاتس')) {
      return const Color(0xFF10B981);
    }
    return const Color(0xFFA78BFA);
  }

  // ---- Calendar Navigation ----
  void selectDate(Jalali date) {
    selectedDate = date;
    visibleMonth = Jalali(date.year, date.month, 1);
    notifyListeners();
  }

  void prevMonth() {
    if (visibleMonth.month == 1) {
      visibleMonth = Jalali(visibleMonth.year - 1, 12, 1);
    } else {
      visibleMonth = Jalali(visibleMonth.year, visibleMonth.month - 1, 1);
    }
    notifyListeners();
  }

  void nextMonth() {
    if (visibleMonth.month == 12) {
      visibleMonth = Jalali(visibleMonth.year + 1, 1, 1);
    } else {
      visibleMonth = Jalali(visibleMonth.year, visibleMonth.month + 1, 1);
    }
    notifyListeners();
  }

  void goToday() {
    final now = Jalali.now();
    selectedDate = now;
    visibleMonth = Jalali(now.year, now.month, 1);
    notifyListeners();
  }

  // ---- Queries ----
  List<ClassSession> sessionsForKey(String dateKey, {bool applyShiftFilter = false}) {
    final list = sessions.where((s) {
      if (s.dateKey != dateKey) return false;
      if (applyShiftFilter && shiftFilter != 'all') {
        final cls = findClass(s.classId);
        if (cls != null) {
          final isMorning = cls.startMinutesOfDay < 13 * 60;
          if (shiftFilter == 'morning' && !isMorning) return false;
          if (shiftFilter == 'evening' && isMorning) return false;
        }
      }
      return true;
    }).toList();
    list.sort((a, b) {
      final ca = findClass(a.classId);
      final cb = findClass(b.classId);
      return (ca?.startTime ?? '99:99').compareTo(cb?.startTime ?? '99:99');
    });
    return list;
  }

  CoachClass? findClass(String classId) {
    for (final c in classes) {
      if (c.id == classId) return c;
    }
    return null;
  }

  WorkoutPoster? findPoster(String posterId) {
    for (final p in posters) {
      if (p.id == posterId) return p;
    }
    return null;
  }

  String disciplineName(String id) {
    for (final d in disciplines) {
      if (d.id == id) return d.name;
    }
    return 'سایر';
  }

  List<WorkoutPoster> get filteredPosters {
    final q = filterSearch.trim().toLowerCase();
    return posters.where((p) {
      if (p.isArchived != showArchivedPosters) return false;
      if (filterDisciplineId != 'all' && p.disciplineId != filterDisciplineId) return false;
      if (filterSubstyle != 'all' && p.substyle != filterSubstyle) return false;
      if (filterAgeGroup != 'all' && p.ageGroup != filterAgeGroup) return false;
      if (filterDifficulty != 'all' && p.difficulty != filterDifficulty) return false;
      if (q.isNotEmpty) {
        final hay = '${p.title} ${p.substyle} ${p.targetGroup} ${p.ageGroup} ${p.difficulty} ${p.tags} ${disciplineName(p.disciplineId)}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  // Monthly progress stats for segmented dot progress bar
  ({int completed, int total}) monthlyStats(int jy, int jm) {
    final prefix = '$jy-${jm.toString().padLeft(2, '0')}-';
    final monthSessions = sessions.where((s) => s.dateKey.startsWith(prefix)).toList();
    final done = monthSessions.where((s) => s.completed).length;
    return (completed: done, total: monthSessions.length);
  }

  /// آمار تعادل تمرینی ماهانه (#17)
  Map<String, int> monthlyStyleBreakdown(int jy, int jm) {
    final counts = <String, int>{
      'قدرتی': 0,
      'هوازی': 0,
      'فانکشنال': 0,
      'موبیلیتی': 0,
    };
    final prefix = '$jy-${jm.toString().padLeft(2, '0')}-';
    for (final s in sessions) {
      if (!s.dateKey.startsWith(prefix)) continue;
      for (final ids in s.groupPosters.values) {
        for (final pid in ids) {
          final p = findPoster(pid);
          if (p == null) continue;
          final sub = p.substyle.toLowerCase();
          if (sub.contains('قدرت') || sub.contains('بالاتنه') || sub.contains('پایین')) {
            counts['قدرتی'] = (counts['قدرتی'] ?? 0) + 1;
          } else if (sub.contains('هوازی') || sub.contains('hiit') || sub.contains('استقامت')) {
            counts['هوازی'] = (counts['هوازی'] ?? 0) + 1;
          } else if (sub.contains('فانکشنال') || sub.contains('مداری') || sub.contains('چابکی')) {
            counts['فانکشنال'] = (counts['فانکشنال'] ?? 0) + 1;
          } else if (sub.contains('موبیلیتی') || sub.contains('کشش') || sub.contains('انعطاف') || sub.contains('پیلاتس')) {
            counts['موبیلیتی'] = (counts['موبیلیتی'] ?? 0) + 1;
          }
        }
      }
    }
    return counts;
  }

  /// شمارش معکوس کلاس بعدی (#9)
  ({ClassSession session, CoachClass coachClass, DateTime startAt})? nextUpcomingSession() {
    final now = DateTime.now();
    ({ClassSession session, CoachClass coachClass, DateTime startAt})? best;
    for (final s in sessions) {
      if (s.completed) continue;
      final cls = findClass(s.classId);
      if (cls == null) continue;
      final j = JalaliHelpers.parseKey(s.dateKey);
      final g = j.toDateTime();
      final parts = cls.startTime.split(':');
      final hh = int.tryParse(parts.isNotEmpty ? parts[0] : '8') ?? 8;
      final mm = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
      final startAt = DateTime(g.year, g.month, g.day, hh, mm);
      if (startAt.isBefore(now.subtract(const Duration(minutes: 15)))) continue;
      if (best == null || startAt.isBefore(best.startAt)) {
        best = (session: s, coachClass: cls, startAt: startAt);
      }
    }
    return best;
  }

  /// #25 Export Today Widget JSON Snapshot
  Future<File> exportTodayWidgetSnapshot() async {
    final today = Jalali.now();
    final todayKey = JalaliHelpers.toKey(today);
    final list = sessionsForKey(todayKey);
    final items = <Map<String, dynamic>>[];
    for (final s in list) {
      final cls = findClass(s.classId);
      if (cls == null) continue;
      items.add({
        'className': cls.name,
        'startTime': cls.startTime,
        'endTime': cls.endTime,
        'completed': s.completed,
        'postersCount': s.totalPostersCount,
        'glowColorKey': cls.glowColorKey,
      });
    }
    final payload = {
      'coach': 'علی اسدی',
      'dateKey': todayKey,
      'dateLabel': JalaliHelpers.formatFull(today),
      'sessionsCount': items.length,
      'completedCount': list.where((s) => s.completed).length,
      'sessions': items,
      'updatedAt': DateTime.now().toIso8601String(),
    };
    return _db.writeTodayWidgetSnapshot(payload);
  }

  Future<void> _safeExportWidgetSnapshot() async {
    try {
      await exportTodayWidgetSnapshot();
    } catch (_) {
      // Non-critical background snapshot; never block UI updates
    }
  }

  /// تشخیص تداخل زمانی کلاس‌ها (#5)
  List<String> findTimeConflicts({
    required CoachClass targetClass,
    required List<Jalali> dates,
  }) {
    final conflicts = <String>[];
    for (final d in dates) {
      final key = JalaliHelpers.toKey(d);
      for (final s in sessionsForKey(key)) {
        if (s.classId == targetClass.id) continue;
        final existing = findClass(s.classId);
        if (existing != null && targetClass.overlapsWith(existing)) {
          conflicts.add('${JalaliHelpers.formatFull(d)} ← تداخل با «${existing.name}» (${JalaliHelpers.toFa(existing.startTime)}-${JalaliHelpers.toFa(existing.endTime)})');
        }
      }
    }
    return conflicts;
  }

  // ---- Holidays & #33 Lunar Holiday Pack ----
  Future<void> toggleCustomHoliday(String dateKey, String? reason) async {
    if (reason == null) {
      customHolidays.remove(dateKey);
    } else {
      customHolidays[dateKey] = reason;
    }
    await _db.setCustomHoliday(dateKey, reason);
    notifyListeners();
  }

  Future<int> applyLunarHolidayPack() async {
    int added = 0;
    for (final entry in JalaliHelpers.lunarHolidayPresets1404to1406.entries) {
      if (!customHolidays.containsKey(entry.key)) {
        customHolidays[entry.key] = entry.value;
        await _db.setCustomHoliday(entry.key, entry.value);
        added++;
      }
    }
    notifyListeners();
    return added;
  }

  // ---- Classes CRUD ----
  Future<void> saveClass(CoachClass cls) async {
    final idx = classes.indexWhere((c) => c.id == cls.id);
    if (idx >= 0) {
      classes[idx] = cls;
    } else {
      classes.add(cls);
    }
    notifyListeners();
    await _db.upsertClass(cls);
    await _safeExportWidgetSnapshot();
  }

  Future<void> deleteClass(String classId) async {
    final toCancel = sessions.where((s) => s.classId == classId).toList();
    classes.removeWhere((c) => c.id == classId);
    sessions.removeWhere((s) => s.classId == classId);
    notifyListeners();
    await _db.deleteClass(classId);
    for (final s in toCancel) {
      await _notif.cancelSessionReminder(s.id);
    }
    await _safeExportWidgetSnapshot();
  }

  Future<void> addGroupMember(String classId, String groupId, String memberName) async {
    final idx = classes.indexWhere((c) => c.id == classId);
    if (idx < 0) return;
    final grp = classes[idx].groups.where((g) => g.id == groupId);
    if (grp.isEmpty) return;
    if (!grp.first.members.contains(memberName)) {
      grp.first.members.add(memberName);
      await _db.upsertClass(classes[idx]);
      notifyListeners();
    }
  }

  Future<void> removeGroupMember(String classId, String groupId, String memberName) async {
    final idx = classes.indexWhere((c) => c.id == classId);
    if (idx < 0) return;
    final grp = classes[idx].groups.where((g) => g.id == groupId);
    if (grp.isEmpty) return;
    grp.first.members.remove(memberName);
    await _db.upsertClass(classes[idx]);
    notifyListeners();
  }

  // ---- Sessions & Bulk Scheduling ----
  Future<bool> addSessionToDate(
    String dateKey,
    String classId, {
    String? rangeType,
  }) async {
    final existingIdx = sessions.indexWhere((s) => s.dateKey == dateKey && s.classId == classId);
    if (existingIdx >= 0) {
      if (rangeType != null && sessions[existingIdx].rangeType != rangeType) {
        sessions[existingIdx].rangeType = rangeType;
        await _db.upsertSession(sessions[existingIdx]);
        notifyListeners();
      }
      return false;
    }
    final session = ClassSession(
      id: 'occ_${_uuid.v4()}',
      dateKey: dateKey,
      classId: classId,
      rangeType: rangeType,
    );
    sessions.add(session);
    notifyListeners();
    await _db.upsertSession(session);
    final cls = findClass(classId);
    if (cls != null) await _notif.scheduleSessionReminder(session, cls);
    await _safeExportWidgetSnapshot();
    return true;
  }

  Future<int> bulkScheduleClass({
    required String classId,
    required List<Jalali> dates,
    required SchedulePattern pattern,
  }) async {
    final rt = switch (pattern) {
      SchedulePattern.even => 'even',
      SchedulePattern.odd => 'odd',
      SchedulePattern.custom => 'custom',
    };
    int added = 0;
    for (final d in dates) {
      final ok = await addSessionToDate(JalaliHelpers.toKey(d), classId, rangeType: rt);
      if (ok) added++;
    }
    if (dates.isNotEmpty) {
      visibleMonth = Jalali(dates.first.year, dates.first.month, 1);
      selectedDate = dates.first;
    }
    notifyListeners();
    return added;
  }

  /// #28 Quick Reschedule / Make-Up Day preserving all posters, notes, equipment & attendance
  Future<String?> rescheduleSession(String sessionId, String newDateKey) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return null;
    final s = sessions[idx];
    final oldKey = s.dateKey;
    if (oldKey == newDateKey) return oldKey;
    final hasConflict = sessions.any((x) => x.id != s.id && x.classId == s.classId && x.dateKey == newDateKey);
    if (hasConflict) return null;
    s.dateKey = newDateKey;
    notifyListeners();
    await _notif.cancelSessionReminder(s.id);
    await _db.upsertSession(s);
    final cls = findClass(s.classId);
    if (cls != null && !s.completed) {
      await _notif.scheduleSessionReminder(s, cls);
    }
    await _safeExportWidgetSnapshot();
    return oldKey;
  }

  /// #29 Pre-Class Equipment Checklist toggle
  Future<void> toggleEquipmentItem(String sessionId, String item) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final s = sessions[idx];
    if (s.equipmentChecked.contains(item)) {
      s.equipmentChecked.remove(item);
    } else {
      s.equipmentChecked.add(item);
    }
    notifyListeners();
    await _db.upsertSession(s);
  }

  Future<void> toggleSessionCompleted(String sessionId) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final s = sessions[idx];
    s.completed = !s.completed;
    notifyListeners();
    await _db.upsertSession(s);
    if (s.completed) {
      await _notif.cancelSessionReminder(s.id);
    } else {
      final cls = findClass(s.classId);
      if (cls != null) await _notif.scheduleSessionReminder(s, cls);
    }
    await _safeExportWidgetSnapshot();
  }

  /// تیک «انجام شد» مجزا برای هر زیرگروه (#10)
  Future<void> toggleGroupCompleted(String sessionId, String groupId, List<String> allGroupIds) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final s = sessions[idx];
    final next = !(s.groupCompleted[groupId] ?? false);
    s.groupCompleted[groupId] = next;
    if (allGroupIds.isNotEmpty && allGroupIds.every((gid) => s.groupCompleted[gid] == true)) {
      s.completed = true;
      notifyListeners();
      await _notif.cancelSessionReminder(s.id);
    } else if (!next) {
      s.completed = false;
      notifyListeners();
    } else {
      notifyListeners();
    }
    await _db.upsertSession(s);
    await _safeExportWidgetSnapshot();
  }

  Future<void> updateSessionPostNote(String sessionId, String note) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    sessions[idx].postNote = note;
    await _db.upsertSession(sessions[idx]);
    notifyListeners();
  }

  /// ثبت یادداشت سریع بعد از کلاس همراه با تاریخچه (#16)
  Future<void> addGroupNote(String sessionId, String groupId, String text) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final s = sessions[idx];
    final history = s.groupNoteHistory.putIfAbsent(groupId, () => []);
    final now = DateTime.now();
    final stamp = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    history.insert(0, {'text': text, 'at': '${JalaliHelpers.formatFull(Jalali.now())} - ${JalaliHelpers.toFa(stamp)}'});
    await _db.upsertSession(s);
    notifyListeners();
  }

  /// حضور و غیاب سریع هر عضو گروه (#18)
  Future<void> toggleAttendance(String sessionId, String groupId, String memberName) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final s = sessions[idx];
    final list = s.groupAttendance.putIfAbsent(groupId, () => []);
    if (list.contains(memberName)) {
      list.remove(memberName);
    } else {
      list.add(memberName);
    }
    notifyListeners();
    await _db.upsertSession(s);
  }

  Future<ClassSession?> deleteSession(String sessionId) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return null;
    final removed = sessions.removeAt(idx);
    // Notify immediately so the workout day disappears instantaneously without switching tabs
    notifyListeners();
    try {
      await _db.deleteSession(sessionId);
    } catch (_) {
      // Roll back only if SQLite deletion genuinely fails
      if (!sessions.any((s) => s.id == removed.id)) {
        sessions.insert(idx.clamp(0, sessions.length), removed);
        notifyListeners();
      }
      rethrow;
    }
    await _notif.cancelSessionReminder(sessionId);
    await _safeExportWidgetSnapshot();
    return removed;
  }

  /// #39 Undo restore deleted session (duplicate-safe + instant UI)
  Future<void> restoreSessionObject(ClassSession session) async {
    if (!sessions.any((s) => s.id == session.id)) {
      sessions.add(session);
      notifyListeners();
    }
    await _db.upsertSession(session);
    final cls = findClass(session.classId);
    if (cls != null && !session.completed) {
      await _notif.scheduleSessionReminder(session, cls);
    }
    await _safeExportWidgetSnapshot();
  }

  // ---- Poster DB, #35 Archive & Group Attachment ----
  Future<WorkoutPoster> addPosterFromPath({
    required String sourcePath,
    required String title,
    required String disciplineId,
    required String substyle,
    String targetGroup = '',
    String ageGroup = '',
    String difficulty = '',
    String tags = '',
  }) async {
    final id = 'pst_${_uuid.v4()}';
    final savedPath = await _db.copyImagePermanently(sourcePath, id);
    final poster = WorkoutPoster(
      id: id,
      title: title,
      disciplineId: disciplineId,
      substyle: substyle,
      targetGroup: targetGroup,
      ageGroup: ageGroup,
      difficulty: difficulty,
      tags: tags,
      filePath: savedPath,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    posters.insert(0, poster);
    await _db.upsertPoster(poster);
    notifyListeners();
    return poster;
  }

  /// تعویض تصویر پوستر با گزینه اعمال روی همه تاریخ‌های آینده (#13)
  Future<void> replacePosterImage(String posterId, String newSourcePath, {bool updateFutureNote = true}) async {
    final idx = posters.indexWhere((p) => p.id == posterId);
    if (idx < 0) return;
    final old = posters[idx];
    final newPath = await _db.copyImagePermanently(newSourcePath, '${old.id}_${DateTime.now().millisecondsSinceEpoch}');
    final oldFile = File(old.filePath);
    if (await oldFile.exists() && old.filePath != newPath) {
      await oldFile.delete();
    }
    final updated = old.copyWith(filePath: newPath);
    posters[idx] = updated;
    await _db.upsertPoster(updated);
    notifyListeners();
  }

  Future<void> archivePoster(String posterId, bool archived) async {
    final idx = posters.indexWhere((p) => p.id == posterId);
    if (idx < 0) return;
    final updated = posters[idx].copyWith(isArchived: archived);
    posters[idx] = updated;
    await _db.upsertPoster(updated);
    notifyListeners();
  }

  /// #35 Auto-archive posters older than 90 days unused
  Future<int> autoArchiveOldPosters({int daysThreshold = 90}) async {
    final cutoffMs = DateTime.now().subtract(Duration(days: daysThreshold)).millisecondsSinceEpoch;
    final cutoffJ = Jalali.fromDateTime(DateTime.now().subtract(Duration(days: daysThreshold)));
    final cutoffKey = JalaliHelpers.toKey(cutoffJ);
    int count = 0;
    for (int i = 0; i < posters.length; i++) {
      final p = posters[i];
      if (p.isArchived) continue;
      final neverUsedAndOld = p.lastUsedDateKey.isEmpty && p.createdAt < cutoffMs;
      final usedLongAgo = p.lastUsedDateKey.isNotEmpty && p.lastUsedDateKey.compareTo(cutoffKey) < 0;
      if (neverUsedAndOld || usedLongAgo) {
        final updated = p.copyWith(isArchived: true);
        posters[i] = updated;
        await _db.upsertPoster(updated);
        count++;
      }
    }
    if (count > 0) notifyListeners();
    return count;
  }

  /// Deletes poster record while keeping image file intact briefly for Undo (#39)
  Future<List<({String sessionId, String groupId})>> deletePoster(WorkoutPoster poster) async {
    final detached = <({String sessionId, String groupId})>[];
    final changedSessions = <ClassSession>[];
    posters.removeWhere((p) => p.id == poster.id);
    for (final s in sessions) {
      bool changed = false;
      s.groupPosters.forEach((gid, list) {
        final before = list.length;
        list.removeWhere((id) => id == poster.id);
        if (list.length != before) {
          changed = true;
          detached.add((sessionId: s.id, groupId: gid));
        }
      });
      if (changed) changedSessions.add(s);
    }
    notifyListeners();
    for (final s in changedSessions) {
      await _db.upsertSession(s);
    }
    await _db.deletePoster(poster, deleteFile: false);
    await _safeExportWidgetSnapshot();
    return detached;
  }

  /// #39 Undo restore deleted poster (duplicate-safe + restores session attachments)
  Future<void> restorePosterObject(
    WorkoutPoster poster, {
    List<({String sessionId, String groupId})> attachments = const [],
  }) async {
    if (!posters.any((p) => p.id == poster.id)) {
      posters.insert(0, poster);
    }
    final changedSessions = <ClassSession>[];
    for (final att in attachments) {
      final idx = sessions.indexWhere((s) => s.id == att.sessionId);
      if (idx < 0) continue;
      final s = sessions[idx];
      final list = s.groupPosters.putIfAbsent(att.groupId, () => []);
      if (!list.contains(poster.id)) {
        list.add(poster.id);
        if (!changedSessions.contains(s)) changedSessions.add(s);
      }
    }
    notifyListeners();
    await _db.upsertPoster(poster);
    for (final s in changedSessions) {
      await _db.upsertSession(s);
    }
    await _safeExportWidgetSnapshot();
  }

  Future<void> _bumpPosterUsage(String posterId, String dateKey) async {
    final idx = posters.indexWhere((p) => p.id == posterId);
    if (idx < 0) return;
    final p = posters[idx];
    final updated = p.copyWith(
      usageCount: p.usageCount + 1,
      lastUsedDateKey: dateKey,
    );
    posters[idx] = updated;
    await _db.upsertPoster(updated);
  }

  Future<void> attachPostersToGroup({
    required String sessionId,
    required String groupId,
    required List<String> posterIds,
  }) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final s = sessions[idx];
    final list = s.groupPosters.putIfAbsent(groupId, () => []);
    final addedIds = <String>[];
    for (final pid in posterIds) {
      if (!list.contains(pid)) {
        list.add(pid);
        addedIds.add(pid);
      }
    }
    if (addedIds.isEmpty) return;
    notifyListeners();
    for (final pid in addedIds) {
      await _bumpPosterUsage(pid, s.dateKey);
    }
    await _db.upsertSession(s);
    await logProgramChange(
      dateKey: s.dateKey,
      classId: s.classId,
      groupName: groupId,
      summary: 'اتصال ${JalaliHelpers.toFa(addedIds.length)} پوستر جدید',
    );
    await _safeExportWidgetSnapshot();
  }

  Future<bool> removePosterFromGroup({
    required String sessionId,
    required String groupId,
    required String posterId,
  }) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return false;
    final s = sessions[idx];
    final list = s.groupPosters[groupId];
    if (list == null) return false;
    final removed = list.remove(posterId);
    if (!removed) return false;
    if (list.isEmpty) {
      s.groupPosters.remove(groupId);
    }
    notifyListeners();
    await _db.upsertSession(s);
    await logProgramChange(
      dateKey: s.dateKey,
      classId: s.classId,
      groupName: groupId,
      summary: 'حذف یک پوستر از برنامه گروه',
    );
    await _safeExportWidgetSnapshot();
    return true;
  }

  /// کپی از جلسه قبلی برای همان کلاس و گروه (#4)
  Future<int> copyPreviousSessionToGroup({
    required String currentDateKey,
    required String currentSessionId,
    required String classId,
    required String groupId,
  }) async {
    final curJ = JalaliHelpers.parseKey(currentDateKey);
    final candidates = sessions.where((s) {
      if (s.classId != classId || s.id == currentSessionId) return false;
      final d = JalaliHelpers.parseKey(s.dateKey);
      if (d.compareTo(curJ) >= 0) return false;
      return (s.groupPosters[groupId]?.isNotEmpty ?? false);
    }).toList();
    if (candidates.isEmpty) return 0;
    candidates.sort((a, b) => b.dateKey.compareTo(a.dateKey));
    final prevIds = candidates.first.groupPosters[groupId] ?? const [];
    if (prevIds.isEmpty) return 0;
    await attachPostersToGroup(sessionId: currentSessionId, groupId: groupId, posterIds: prevIds);
    return prevIds.length;
  }

  /// کپی/انتشار انتخابی پوسترها روی تاریخ‌های انتخاب‌شده (#2)
  Future<void> broadcastPostersToDates({
    required String classId,
    required String groupId,
    required List<String> posterIds,
    required List<String> dateKeys,
    String? rangeType,
  }) async {
    for (final key in dateKeys) {
      await addSessionToDate(key, classId, rangeType: rangeType);
      final matches = sessions.where((s) => s.dateKey == key && s.classId == classId);
      if (matches.isEmpty) continue;
      await attachPostersToGroup(sessionId: matches.first.id, groupId: groupId, posterIds: posterIds);
    }
  }

  // ---- #26 PR Records CRUD ----
  List<PrRecord> prRecordsForGroup(String classId, String groupId) {
    final list = prRecords
        .where((r) => r.classId == classId && r.groupId == groupId)
        .toList();
    list.sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return list;
  }

  double? prDeltaFor(PrRecord current) {
    final same = prRecords
        .where((r) =>
            r.id != current.id &&
            r.classId == current.classId &&
            r.groupId == current.groupId &&
            r.metric.toLowerCase() == current.metric.toLowerCase() &&
            r.dateKey.compareTo(current.dateKey) <= 0)
        .toList();
    if (same.isEmpty) return null;
    same.sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return current.value - same.first.value;
  }

  Future<void> addPrRecord({
    required String classId,
    required String groupId,
    required String metric,
    required double value,
    required String unit,
    required String dateKey,
    String note = '',
  }) async {
    final rec = PrRecord(
      id: 'pr_${_uuid.v4()}',
      classId: classId,
      groupId: groupId,
      metric: metric,
      value: value,
      unit: unit,
      dateKey: dateKey,
      note: note,
    );
    prRecords.insert(0, rec);
    await _db.upsertPrRecord(rec);
    notifyListeners();
  }

  Future<void> deletePrRecord(String id) async {
    prRecords.removeWhere((r) => r.id == id);
    await _db.deletePrRecord(id);
    notifyListeners();
  }

  // ---- #32 Tuition Records CRUD ----
  Future<void> addTuitionRecord({
    required String memberName,
    required String groupLabel,
    required int amountToman,
    required String paidDateKey,
    required String dueDateKey,
    bool isPaid = true,
  }) async {
    final rec = TuitionRecord(
      id: 'tui_${_uuid.v4()}',
      memberName: memberName,
      groupLabel: groupLabel,
      amountToman: amountToman,
      paidDateKey: paidDateKey,
      dueDateKey: dueDateKey,
      isPaid: isPaid,
    );
    tuitionRecords.add(rec);
    tuitionRecords.sort((a, b) => a.dueDateKey.compareTo(b.dueDateKey));
    await _db.upsertTuitionRecord(rec);
    notifyListeners();
  }

  Future<void> toggleTuitionPaid(String id) async {
    final idx = tuitionRecords.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    tuitionRecords[idx].isPaid = !tuitionRecords[idx].isPaid;
    await _db.upsertTuitionRecord(tuitionRecords[idx]);
    notifyListeners();
  }

  Future<void> deleteTuitionRecord(String id) async {
    tuitionRecords.removeWhere((t) => t.id == id);
    await _db.deleteTuitionRecord(id);
    notifyListeners();
  }

  // ---- #34 Global Quick Search ----
  List<SearchHit> globalSearch(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return [];
    final hits = <SearchHit>[];

    for (final c in classes) {
      if (c.name.toLowerCase().contains(q) || c.reminderNote.toLowerCase().contains(q)) {
        hits.add(SearchHit(
          category: 'class',
          title: c.name,
          subtitle: 'کلاس • ${JalaliHelpers.toFa(c.startTime)} تا ${JalaliHelpers.toFa(c.endTime)}',
        ));
      }
      for (final g in c.groups) {
        if (g.name.toLowerCase().contains(q) || g.injuryNote.toLowerCase().contains(q)) {
          hits.add(SearchHit(
            category: 'class',
            title: '${c.name} ← ${g.name}',
            subtitle: g.injuryNote.isNotEmpty ? 'محدودیت: ${g.injuryNote}' : 'زیرگروه',
          ));
        }
      }
    }

    for (final p in posters) {
      final hay = '${p.title} ${p.substyle} ${p.tags} ${p.targetGroup} ${p.difficulty}'.toLowerCase();
      if (hay.contains(q)) {
        hits.add(SearchHit(
          category: 'poster',
          title: p.title,
          subtitle: '${p.isArchived ? 'آرشیو • ' : ''}${disciplineName(p.disciplineId)} / ${p.substyle}',
        ));
      }
    }

    for (final s in sessions) {
      final cls = findClass(s.classId);
      final d = JalaliHelpers.parseKey(s.dateKey);
      final dStr = JalaliHelpers.formatFull(d);
      if (s.dateKey.contains(q) || dStr.toLowerCase().contains(q) || (cls?.name.toLowerCase().contains(q) ?? false)) {
        hits.add(SearchHit(
          category: 'session',
          title: '${cls?.name ?? 'کلاس'} — $dStr',
          subtitle: s.completed ? 'انجام‌شده' : 'برنامه‌ریزی‌شده',
          dateKey: s.dateKey,
        ));
      }
      if (s.postNote.toLowerCase().contains(q)) {
        hits.add(SearchHit(
          category: 'note',
          title: 'یادداشت جلسه (${cls?.name ?? ''})',
          subtitle: s.postNote,
          dateKey: s.dateKey,
        ));
      }
      s.groupNoteHistory.forEach((gid, list) {
        for (final entry in list) {
          final txt = entry['text'] ?? '';
          if (txt.toLowerCase().contains(q)) {
            hits.add(SearchHit(
              category: 'note',
              title: 'یادداشت گروه • $dStr',
              subtitle: txt,
              dateKey: s.dateKey,
            ));
          }
        }
      });
    }

    for (final r in prRecords) {
      if (r.metric.toLowerCase().contains(q) || r.note.toLowerCase().contains(q)) {
        hits.add(SearchHit(
          category: 'pr',
          title: 'رکورد ${r.metric}: ${JalaliHelpers.toFa(r.value.toString())} ${r.unit}',
          subtitle: JalaliHelpers.formatFull(JalaliHelpers.parseKey(r.dateKey)),
          dateKey: r.dateKey,
        ));
      }
    }

    for (final t in tuitionRecords) {
      if (t.memberName.toLowerCase().contains(q) || t.groupLabel.toLowerCase().contains(q)) {
        hits.add(SearchHit(
          category: 'tuition',
          title: 'شهریه: ${t.memberName}',
          subtitle: '${t.isPaid ? 'پرداخت‌شده' : 'معوق'} • سررسید ${JalaliHelpers.toFa(t.dueDateKey)}',
        ));
      }
    }

    return hits.take(40).toList();
  }

  // ---- Training Packs (#14) ----
  Future<void> saveTrainingPack({
    required String name,
    String description = '',
    required List<String> posterIds,
  }) async {
    final pack = TrainingPack(
      id: 'pack_${_uuid.v4()}',
      name: name,
      description: description,
      posterIds: posterIds,
    );
    trainingPacks.add(pack);
    await _db.upsertTrainingPack(pack);
    notifyListeners();
  }

  Future<void> deleteTrainingPack(String id) async {
    trainingPacks.removeWhere((p) => p.id == id);
    await _db.deleteTrainingPack(id);
    notifyListeners();
  }

  // ---- Week Templates (#3) ----
  Future<void> saveCurrentWeekAsTemplate(String name) async {
    final startOfWeek = selectedDate.addDays(-JalaliHelpers.iranianWeekdayIndex(selectedDate));
    final daysMap = <int, List<WeekTemplateEntry>>{};
    for (int i = 0; i < 7; i++) {
      final d = startOfWeek.addDays(i);
      final key = JalaliHelpers.toKey(d);
      final list = sessionsForKey(key);
      if (list.isEmpty) continue;
      daysMap[i] = list
          .map((s) => WeekTemplateEntry(
                classId: s.classId,
                groupPosters: s.groupPosters.map((k, v) => MapEntry(k, List<String>.from(v))),
              ))
          .toList();
    }
    final tpl = WeekTemplate(id: 'wt_${_uuid.v4()}', name: name, days: daysMap);
    weekTemplates.add(tpl);
    await _db.upsertWeekTemplate(tpl);
    notifyListeners();
  }

  Future<int> applyWeekTemplate(WeekTemplate tpl, Jalali targetWeekStart, {int weeksCount = 1}) async {
    int count = 0;
    final alignedStart = targetWeekStart.addDays(-JalaliHelpers.iranianWeekdayIndex(targetWeekStart));
    for (int w = 0; w < weeksCount; w++) {
      for (final entry in tpl.days.entries) {
        final d = alignedStart.addDays(w * 7 + entry.key);
        final key = JalaliHelpers.toKey(d);
        for (final item in entry.value) {
          if (findClass(item.classId) == null) continue;
          await addSessionToDate(key, item.classId, rangeType: 'custom');
          final matches = sessions.where((s) => s.dateKey == key && s.classId == item.classId);
          if (matches.isEmpty) continue;
          final target = matches.first;
          for (final gp in item.groupPosters.entries) {
            await attachPostersToGroup(sessionId: target.id, groupId: gp.key, posterIds: gp.value);
          }
          count++;
        }
      }
    }
    notifyListeners();
    return count;
  }

  Future<void> deleteWeekTemplate(String id) async {
    weekTemplates.removeWhere((w) => w.id == id);
    await _db.deleteWeekTemplate(id);
    notifyListeners();
  }

  // ---- Share Weekly Schedule Text (#19) ----
  String buildWeeklyScheduleText() {
    final startOfWeek = selectedDate.addDays(-JalaliHelpers.iranianWeekdayIndex(selectedDate));
    final buf = StringBuffer();
    buf.writeln('📅 برنامه هفتگی مربی علی اسدی');
    buf.writeln('از ${JalaliHelpers.formatFull(startOfWeek)}');
    buf.writeln('────────────────');
    for (int i = 0; i < 7; i++) {
      final d = startOfWeek.addDays(i);
      final key = JalaliHelpers.toKey(d);
      final list = sessionsForKey(key);
      if (list.isEmpty) continue;
      buf.writeln('• ${JalaliHelpers.formatFull(d)}:');
      for (final s in list) {
        final cls = findClass(s.classId);
        if (cls == null) continue;
        buf.writeln('   - ${cls.name} (${JalaliHelpers.toFa(cls.startTime)} تا ${JalaliHelpers.toFa(cls.endTime)})');
      }
    }
    return buf.toString();
  }

  // ---- Taxonomy CRUD ----
  Future<void> addDiscipline(String name) async {
    final disc = Discipline(id: 'disc_${_uuid.v4()}', name: name, substyles: ['عمومی']);
    disciplines.add(disc);
    await _db.upsertDiscipline(disc);
    notifyListeners();
  }

  Future<void> deleteDiscipline(String id) async {
    if (disciplines.length <= 1) return;
    disciplines.removeWhere((d) => d.id == id);
    await _db.deleteDiscipline(id);
    notifyListeners();
  }

  Future<void> addSubstyle(String disciplineId, String substyle) async {
    final idx = disciplines.indexWhere((d) => d.id == disciplineId);
    if (idx < 0) return;
    if (!disciplines[idx].substyles.contains(substyle)) {
      disciplines[idx].substyles.add(substyle);
      await _db.upsertDiscipline(disciplines[idx]);
      notifyListeners();
    }
  }

  Future<void> removeSubstyle(String disciplineId, String substyle) async {
    final idx = disciplines.indexWhere((d) => d.id == disciplineId);
    if (idx < 0) return;
    disciplines[idx].substyles.remove(substyle);
    await _db.upsertDiscipline(disciplines[idx]);
    notifyListeners();
  }

  void setDbFilters({
    String? disciplineId,
    String? substyle,
    String? ageGroup,
    String? difficulty,
    String? search,
  }) {
    if (disciplineId != null) {
      filterDisciplineId = disciplineId;
      filterSubstyle = 'all';
    }
    if (substyle != null) filterSubstyle = substyle;
    if (ageGroup != null) filterAgeGroup = ageGroup;
    if (difficulty != null) filterDifficulty = difficulty;
    if (search != null) filterSearch = search;
    notifyListeners();
  }

  // ---- Backup & Restore ----
  Future<File> exportBackup() async {
    isBackupBusy = true;
    notifyListeners();
    try {
      final file = await _db.exportBackupJsonFile(
        disciplines: disciplines,
        classes: classes,
        sessions: sessions,
        customHolidays: customHolidays,
        posters: posters,
        trainingPacks: trainingPacks,
        weekTemplates: weekTemplates,
        prRecords: prRecords,
        tuitionRecords: tuitionRecords,
        memberProfiles: memberProfiles,
        equipmentInventory: equipmentInventory,
        changeLogs: changeLogs,
      );
      lastBackupAt = DateTime.now();
      localBackups = await _db.listLocalBackups();
      return file;
    } finally {
      isBackupBusy = false;
      notifyListeners();
    }
  }

  Future<void> refreshLocalBackups() async {
    localBackups = await _db.listLocalBackups();
    notifyListeners();
  }

  Future<void> restoreFromLocalBackup(LocalBackupInfo info) async {
    isBackupBusy = true;
    notifyListeners();
    try {
      final rawJson = await _db.readLocalBackupJson(info.path);
      await _db.importBackupJson(rawJson);
      await loadAll();
    } finally {
      isBackupBusy = false;
      notifyListeners();
    }
  }

  Future<void> deleteLocalBackup(LocalBackupInfo info) async {
    await _db.deleteLocalBackup(info.path);
    localBackups = await _db.listLocalBackups();
    notifyListeners();
  }

  Future<void> importBackup(String rawJson) async {
    isBackupBusy = true;
    notifyListeners();
    try {
      await _db.importBackupJson(rawJson);
      await loadAll();
    } finally {
      isBackupBusy = false;
      notifyListeners();
    }
  }

  // ---- #42 Auto Deload Week Reminder ----
  bool get isDeloadWeekSuggested {
    final completedSessions = sessions.where((s) => s.completed).toList();
    if (completedSessions.length < deloadEveryWeeks * 2) return false;
    final today = Jalali.now();
    final startCheck = today.addDays(-deloadEveryWeeks * 7);
    final recentDone = completedSessions.where((s) {
      final d = JalaliHelpers.parseKey(s.dateKey);
      return d.compareTo(startCheck) >= 0 && d.compareTo(today) <= 0;
    }).length;
    return recentDone >= deloadEveryWeeks * 3;
  }

  Future<void> setDeloadEveryWeeks(int weeks) async {
    deloadEveryWeeks = weeks.clamp(3, 8);
    await _db.setMeta('deload_weeks', '$deloadEveryWeeks');
    notifyListeners();
  }

  // ---- #43 Actual Class Duration Logger ----
  Future<void> recordActualDuration(String sessionId, int minutes) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    sessions[idx].actualMinutes = minutes.clamp(1, 300);
    await _db.upsertSession(sessions[idx]);
    notifyListeners();
  }

  // ---- #56 One-Hand Mode & #58 Shift Filter ----
  Future<void> setOneHandMode(bool enabled) async {
    oneHandMode = enabled;
    await _db.setMeta('one_hand_mode', enabled ? '1' : '0');
    notifyListeners();
  }

  void setShiftFilter(String filter) {
    shiftFilter = filter;
    notifyListeners();
  }

  // ---- #46 Member Profiles CRUD ----
  Future<void> upsertMemberProfile(MemberProfile profile) async {
    final idx = memberProfiles.indexWhere((m) => m.id == profile.id);
    if (idx >= 0) {
      memberProfiles[idx] = profile;
    } else {
      memberProfiles.add(profile);
    }
    memberProfiles.sort((a, b) => a.name.compareTo(b.name));
    await _db.upsertMemberProfile(profile);
    notifyListeners();
  }

  Future<void> deleteMemberProfile(String id) async {
    memberProfiles.removeWhere((m) => m.id == id);
    await _db.deleteMemberProfile(id);
    notifyListeners();
  }

  // ---- #47 Monthly Attendance Percentage per Member ----
  ({int present, int total, int percent}) memberMonthlyAttendance(String memberName, int jy, int jm) {
    final prefix = '$jy-${jm.toString().padLeft(2, '0')}-';
    int present = 0;
    int total = 0;
    for (final s in sessions) {
      if (!s.dateKey.startsWith(prefix)) continue;
      final cls = findClass(s.classId);
      if (cls == null) continue;
      for (final g in cls.groups) {
        if (!g.members.contains(memberName)) continue;
        total++;
        if ((s.groupAttendance[g.id] ?? const []).contains(memberName)) {
          present++;
        }
      }
    }
    final pct = total == 0 ? 100 : ((present / total) * 100).round();
    return (present: present, total: total, percent: pct);
  }

  // ---- #48 Members Who Missed 2+ Consecutive Recent Sessions ----
  List<String> missedConsecutiveMembers() {
    final out = <String>{};
    for (final cls in classes) {
      final clsSessions = sessions.where((s) => s.classId == cls.id).toList()
        ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
      if (clsSessions.length < 2) continue;
      final lastTwo = clsSessions.take(2).toList();
      for (final g in cls.groups) {
        for (final member in g.members) {
          final missedBoth = lastTwo.every((s) => !(s.groupAttendance[g.id] ?? const []).contains(member));
          if (missedBoth) out.add(member);
        }
      }
    }
    return out.toList();
  }

  // ---- #50 PR Progress Series for pure-Flutter CustomPainter chart ----
  List<({String label, double value})> prSeriesForMetric(String metric) {
    final q = metric.trim().toLowerCase();
    final matched = prRecords
        .where((r) => q.isEmpty || r.metric.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
    return matched.map((r) => (label: r.dateKey.substring(5), value: r.value)).toList();
  }

  // ---- #54 Equipment Health & Inventory Tracker ----
  int get damagedEquipmentCount => equipmentInventory.where((e) => e.needsReplacement).length;

  Future<void> toggleEquipmentStatus(String id) async {
    final idx = equipmentInventory.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final cur = equipmentInventory[idx];
    cur.status = cur.needsReplacement ? 'ok' : 'replace';
    await _db.upsertEquipmentItem(cur);
    notifyListeners();
  }

  Future<void> updateEquipmentNote(String id, String note) async {
    final idx = equipmentInventory.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    equipmentInventory[idx].note = note;
    await _db.upsertEquipmentItem(equipmentInventory[idx]);
    notifyListeners();
  }

  // ---- #59 Program Change History Log ----
  Future<void> logProgramChange({
    required String dateKey,
    String classId = '',
    String groupName = '',
    required String summary,
  }) async {
    final entry = ProgramChangeLog(
      id: 'log_${_uuid.v4()}',
      dateKey: dateKey,
      classId: classId,
      groupName: groupName,
      summary: summary,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    changeLogs.insert(0, entry);
    if (changeLogs.length > 200) changeLogs.removeLast();
    await _db.insertProgramChangeLog(entry);
  }

  // ---- #60 Side-by-Side 2-Week Comparison ----
  ({
    int thisWeekSessions,
    int prevWeekSessions,
    int thisWeekPosters,
    int prevWeekPosters,
    Map<String, int> thisWeekStyles,
    Map<String, int> prevWeekStyles,
  }) twoWeekComparison() {
    final curStart = selectedDate.addDays(-JalaliHelpers.iranianWeekdayIndex(selectedDate));
    final prevStart = curStart.addDays(-7);

    int countSess(Jalali start) {
      int n = 0;
      for (int i = 0; i < 7; i++) {
        n += sessionsForKey(JalaliHelpers.toKey(start.addDays(i))).length;
      }
      return n;
    }

    int countPosters(Jalali start) {
      int n = 0;
      for (int i = 0; i < 7; i++) {
        for (final s in sessionsForKey(JalaliHelpers.toKey(start.addDays(i)))) {
          n += s.totalPostersCount;
        }
      }
      return n;
    }

    Map<String, int> countStyles(Jalali start) {
      final m = <String, int>{'قدرتی': 0, 'هوازی': 0, 'فانکشنال': 0, 'موبیلیتی': 0};
      for (int i = 0; i < 7; i++) {
        for (final s in sessionsForKey(JalaliHelpers.toKey(start.addDays(i)))) {
          for (final ids in s.groupPosters.values) {
            for (final pid in ids) {
              final p = findPoster(pid);
              if (p == null) continue;
              final sub = p.substyle.toLowerCase();
              if (sub.contains('قدرت') || sub.contains('بالاتنه') || sub.contains('پایین')) {
                m['قدرتی'] = (m['قدرتی'] ?? 0) + 1;
              } else if (sub.contains('هوازی') || sub.contains('hiit') || sub.contains('استقامت')) {
                m['هوازی'] = (m['هوازی'] ?? 0) + 1;
              } else if (sub.contains('فانکشنال') || sub.contains('مداری') || sub.contains('چابکی')) {
                m['فانکشنال'] = (m['فانکشنال'] ?? 0) + 1;
              } else if (sub.contains('موبیلیتی') || sub.contains('کشش') || sub.contains('انعطاف') || sub.contains('پیلاتس')) {
                m['موبیلیتی'] = (m['موبیلیتی'] ?? 0) + 1;
              }
            }
          }
        }
      }
      return m;
    }

    return (
      thisWeekSessions: countSess(curStart),
      prevWeekSessions: countSess(prevStart),
      thisWeekPosters: countPosters(curStart),
      prevWeekPosters: countPosters(prevStart),
      thisWeekStyles: countStyles(curStart),
      prevWeekStyles: countStyles(prevStart),
    );
  }
}

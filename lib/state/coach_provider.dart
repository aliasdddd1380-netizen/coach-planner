import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:uuid/uuid.dart';

import '../models/class_session.dart';
import '../models/coach_class.dart';
import '../models/discipline.dart';
import '../models/workout_poster.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';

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
  Map<String, String> customHolidays = {};

  // Database filters
  String filterDisciplineId = 'all';
  String filterSubstyle = 'all';
  String filterSearch = '';

  String get selectedDateKey => JalaliHelpers.toKey(selectedDate);

  Future<void> loadAll() async {
    isLoading = true;
    notifyListeners();
    disciplines = await _db.loadDisciplines();
    classes = await _db.loadClasses();
    sessions = await _db.loadSessions();
    posters = await _db.loadPosters();
    customHolidays = await _db.loadCustomHolidays();
    isLoading = false;
    notifyListeners();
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
  List<ClassSession> sessionsForKey(String dateKey) {
    final list = sessions.where((s) => s.dateKey == dateKey).toList();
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
      if (filterDisciplineId != 'all' && p.disciplineId != filterDisciplineId) return false;
      if (filterSubstyle != 'all' && p.substyle != filterSubstyle) return false;
      if (q.isNotEmpty) {
        final hay = '${p.title} ${p.substyle} ${p.targetGroup} ${p.tags} ${disciplineName(p.disciplineId)}'.toLowerCase();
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

  // ---- Holidays ----
  Future<void> toggleCustomHoliday(String dateKey, String? reason) async {
    if (reason == null) {
      customHolidays.remove(dateKey);
    } else {
      customHolidays[dateKey] = reason;
    }
    await _db.setCustomHoliday(dateKey, reason);
    notifyListeners();
  }

  // ---- Classes CRUD ----
  Future<void> saveClass(CoachClass cls) async {
    final idx = classes.indexWhere((c) => c.id == cls.id);
    if (idx >= 0) {
      classes[idx] = cls;
    } else {
      classes.add(cls);
    }
    await _db.upsertClass(cls);
    notifyListeners();
  }

  Future<void> deleteClass(String classId) async {
    final toCancel = sessions.where((s) => s.classId == classId).toList();
    for (final s in toCancel) {
      await _notif.cancelSessionReminder(s.id);
    }
    classes.removeWhere((c) => c.id == classId);
    sessions.removeWhere((s) => s.classId == classId);
    await _db.deleteClass(classId);
    notifyListeners();
  }

  // ---- Sessions & Bulk Scheduling ----
  Future<bool> addSessionToDate(String dateKey, String classId) async {
    final exists = sessions.any((s) => s.dateKey == dateKey && s.classId == classId);
    if (exists) return false;
    final session = ClassSession(
      id: 'occ_${_uuid.v4()}',
      dateKey: dateKey,
      classId: classId,
    );
    sessions.add(session);
    await _db.upsertSession(session);
    final cls = findClass(classId);
    if (cls != null) await _notif.scheduleSessionReminder(session, cls);
    notifyListeners();
    return true;
  }

  Future<int> bulkScheduleClass({
    required String classId,
    required List<Jalali> dates,
  }) async {
    int added = 0;
    for (final d in dates) {
      final ok = await addSessionToDate(JalaliHelpers.toKey(d), classId);
      if (ok) added++;
    }
    return added;
  }

  Future<void> toggleSessionCompleted(String sessionId) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final s = sessions[idx];
    s.completed = !s.completed;
    await _db.upsertSession(s);
    if (s.completed) {
      await _notif.cancelSessionReminder(s.id);
    } else {
      final cls = findClass(s.classId);
      if (cls != null) await _notif.scheduleSessionReminder(s, cls);
    }
    notifyListeners();
  }

  Future<void> updateSessionPostNote(String sessionId, String note) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    sessions[idx].postNote = note;
    await _db.upsertSession(sessions[idx]);
    notifyListeners();
  }

  Future<void> deleteSession(String sessionId) async {
    await _notif.cancelSessionReminder(sessionId);
    sessions.removeWhere((s) => s.id == sessionId);
    await _db.deleteSession(sessionId);
    notifyListeners();
  }

  // ---- Poster DB & Group Attachment ----
  Future<WorkoutPoster> addPosterFromPath({
    required String sourcePath,
    required String title,
    required String disciplineId,
    required String substyle,
    String targetGroup = '',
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
      tags: tags,
      filePath: savedPath,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    posters.insert(0, poster);
    await _db.upsertPoster(poster);
    notifyListeners();
    return poster;
  }

  Future<void> replacePosterImage(String posterId, String newSourcePath) async {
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

  Future<void> deletePoster(WorkoutPoster poster) async {
    posters.removeWhere((p) => p.id == poster.id);
    for (final s in sessions) {
      bool changed = false;
      s.groupPosters.forEach((gid, list) {
        final before = list.length;
        list.removeWhere((id) => id == poster.id);
        if (list.length != before) changed = true;
      });
      if (changed) await _db.upsertSession(s);
    }
    await _db.deletePoster(poster);
    notifyListeners();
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
    for (final pid in posterIds) {
      if (!list.contains(pid)) list.add(pid);
    }
    await _db.upsertSession(s);
    notifyListeners();
  }

  Future<void> removePosterFromGroup({
    required String sessionId,
    required String groupId,
    required String posterId,
  }) async {
    final idx = sessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0) return;
    final s = sessions[idx];
    s.groupPosters[groupId]?.remove(posterId);
    await _db.upsertSession(s);
    notifyListeners();
  }

  Future<void> bulkApplyPosters({
    required String classId,
    required String groupId,
    required List<String> posterIds,
    required List<Jalali> dates,
  }) async {
    for (final d in dates) {
      final key = JalaliHelpers.toKey(d);
      await addSessionToDate(key, classId);
      final target = sessions.firstWhere((s) => s.dateKey == key && s.classId == classId);
      await attachPostersToGroup(sessionId: target.id, groupId: groupId, posterIds: posterIds);
    }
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

  void setDbFilters({String? disciplineId, String? substyle, String? search}) {
    if (disciplineId != null) {
      filterDisciplineId = disciplineId;
      filterSubstyle = 'all';
    }
    if (substyle != null) filterSubstyle = substyle;
    if (search != null) filterSearch = search;
    notifyListeners();
  }

  // ---- Backup & Restore ----
  Future<File> exportBackup() async {
    return _db.exportBackupJsonFile(
      disciplines: disciplines,
      classes: classes,
      sessions: sessions,
      customHolidays: customHolidays,
      posters: posters,
    );
  }

  Future<void> importBackup(String rawJson) async {
    await _db.importBackupJson(rawJson);
    await loadAll();
  }
}

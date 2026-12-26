import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/class_session.dart';
import '../models/coach_class.dart';
import '../models/coach_extras.dart';
import '../models/discipline.dart';
import '../models/pr_record.dart';
import '../models/training_pack.dart';
import '../models/tuition_record.dart';
import '../models/week_template.dart';
import '../models/workout_poster.dart';

class LocalBackupInfo {
  final String name;
  final String path;
  final int sizeBytes;
  final DateTime modifiedAt;

  const LocalBackupInfo({
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.modifiedAt,
  });
}

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, 'ali_asadi_coach.db');
    _db = await openDatabase(
      dbPath,
      version: 4,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE disciplines (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            substyles TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE classes (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            start_time TEXT NOT NULL,
            end_time TEXT NOT NULL,
            lead_minutes INTEGER NOT NULL,
            reminder_note TEXT NOT NULL,
            glow_color_key TEXT NOT NULL DEFAULT 'indigo',
            warmup_note TEXT NOT NULL DEFAULT '',
            cooldown_note TEXT NOT NULL DEFAULT '',
            groups_json TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE sessions (
            id TEXT PRIMARY KEY,
            date_key TEXT NOT NULL,
            class_id TEXT NOT NULL,
            completed INTEGER NOT NULL,
            post_note TEXT NOT NULL,
            range_type TEXT NOT NULL DEFAULT '',
            group_posters_json TEXT NOT NULL,
            group_completed_json TEXT NOT NULL DEFAULT '{}',
            group_notes_json TEXT NOT NULL DEFAULT '{}',
            group_attendance_json TEXT NOT NULL DEFAULT '{}',
            equipment_checked_json TEXT NOT NULL DEFAULT '[]',
            actual_minutes INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE posters (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            discipline_id TEXT NOT NULL,
            substyle TEXT NOT NULL,
            target_group TEXT NOT NULL,
            age_group TEXT NOT NULL DEFAULT '',
            difficulty TEXT NOT NULL DEFAULT '',
            tags TEXT NOT NULL,
            file_path TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            usage_count INTEGER NOT NULL DEFAULT 0,
            last_used_date_key TEXT NOT NULL DEFAULT '',
            is_archived INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE custom_holidays (
            date_key TEXT PRIMARY KEY,
            reason TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE training_packs (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            description TEXT NOT NULL,
            poster_ids_json TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE week_templates (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            days_json TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE pr_records (
            id TEXT PRIMARY KEY,
            class_id TEXT NOT NULL,
            group_id TEXT NOT NULL,
            metric TEXT NOT NULL,
            value REAL NOT NULL,
            unit TEXT NOT NULL,
            date_key TEXT NOT NULL,
            note TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE tuition_records (
            id TEXT PRIMARY KEY,
            member_name TEXT NOT NULL,
            group_label TEXT NOT NULL,
            amount_toman INTEGER NOT NULL,
            paid_date_key TEXT NOT NULL,
            due_date_key TEXT NOT NULL,
            is_paid INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE app_meta (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        for (final disc in Discipline.defaultSeed()) {
          await db.insert('disciplines', disc.toMap());
        }
        await db.execute('''
          CREATE TABLE member_profiles (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            class_id TEXT NOT NULL,
            group_id TEXT NOT NULL,
            age TEXT NOT NULL,
            history TEXT NOT NULL,
            goal TEXT NOT NULL,
            emergency_contact TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE equipment_inventory (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            status TEXT NOT NULL,
            note TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE program_change_logs (
            id TEXT PRIMARY KEY,
            date_key TEXT NOT NULL,
            class_id TEXT NOT NULL,
            group_name TEXT NOT NULL,
            summary TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
        for (final eq in EquipmentItem.defaultSeed()) {
          await db.insert('equipment_inventory', eq.toMap());
        }
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _safeAddColumn(db, 'sessions', 'range_type', "TEXT NOT NULL DEFAULT ''");
          await _safeAddColumn(db, 'sessions', 'group_completed_json', "TEXT NOT NULL DEFAULT '{}'");
          await _safeAddColumn(db, 'sessions', 'group_notes_json', "TEXT NOT NULL DEFAULT '{}'");
          await _safeAddColumn(db, 'sessions', 'group_attendance_json', "TEXT NOT NULL DEFAULT '{}'");
          await _safeAddColumn(db, 'posters', 'age_group', "TEXT NOT NULL DEFAULT ''");
          await _safeAddColumn(db, 'posters', 'difficulty', "TEXT NOT NULL DEFAULT ''");
          await _safeAddColumn(db, 'posters', 'usage_count', 'INTEGER NOT NULL DEFAULT 0');
          await _safeAddColumn(db, 'posters', 'last_used_date_key', "TEXT NOT NULL DEFAULT ''");
          await db.execute('''
            CREATE TABLE IF NOT EXISTS training_packs (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              description TEXT NOT NULL,
              poster_ids_json TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS week_templates (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              days_json TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS app_meta (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 3) {
          await _safeAddColumn(db, 'classes', 'glow_color_key', "TEXT NOT NULL DEFAULT 'indigo'");
          await _safeAddColumn(db, 'sessions', 'equipment_checked_json', "TEXT NOT NULL DEFAULT '[]'");
          await _safeAddColumn(db, 'posters', 'is_archived', 'INTEGER NOT NULL DEFAULT 0');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS pr_records (
              id TEXT PRIMARY KEY,
              class_id TEXT NOT NULL,
              group_id TEXT NOT NULL,
              metric TEXT NOT NULL,
              value REAL NOT NULL,
              unit TEXT NOT NULL,
              date_key TEXT NOT NULL,
              note TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS tuition_records (
              id TEXT PRIMARY KEY,
              member_name TEXT NOT NULL,
              group_label TEXT NOT NULL,
              amount_toman INTEGER NOT NULL,
              paid_date_key TEXT NOT NULL,
              due_date_key TEXT NOT NULL,
              is_paid INTEGER NOT NULL DEFAULT 1
            )
          ''');
        }
        if (oldVersion < 4) {
          await _safeAddColumn(db, 'classes', 'warmup_note', "TEXT NOT NULL DEFAULT ''");
          await _safeAddColumn(db, 'classes', 'cooldown_note', "TEXT NOT NULL DEFAULT ''");
          await _safeAddColumn(db, 'sessions', 'actual_minutes', 'INTEGER NOT NULL DEFAULT 0');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS member_profiles (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              class_id TEXT NOT NULL,
              group_id TEXT NOT NULL,
              age TEXT NOT NULL,
              history TEXT NOT NULL,
              goal TEXT NOT NULL,
              emergency_contact TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS equipment_inventory (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              status TEXT NOT NULL,
              note TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS program_change_logs (
              id TEXT PRIMARY KEY,
              date_key TEXT NOT NULL,
              class_id TEXT NOT NULL,
              group_name TEXT NOT NULL,
              summary TEXT NOT NULL,
              created_at INTEGER NOT NULL
            )
          ''');
          final existingEq = await db.query('equipment_inventory');
          if (existingEq.isEmpty) {
            for (final eq in EquipmentItem.defaultSeed()) {
              await db.insert('equipment_inventory', eq.toMap());
            }
          }
        }
      },
    );
    return _db!;
  }

  Future<void> _safeAddColumn(Database db, String table, String col, String def) async {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN $col $def');
    } catch (_) {
      // Column already exists
    }
  }

  Future<Directory> get _postersDir async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'workout_posters'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<String> copyImagePermanently(String sourcePath, String posterId) async {
    final dir = await _postersDir;
    final ext = p.extension(sourcePath).isNotEmpty ? p.extension(sourcePath) : '.jpg';
    final dest = p.join(dir.path, '$posterId$ext');
    await File(sourcePath).copy(dest);
    return dest;
  }

  /// #25 Writes a persistent JSON snapshot ready for future Android home widget XML integration
  Future<File> writeTodayWidgetSnapshot(Map<String, dynamic> snapshot) async {
    final docs = await getApplicationDocumentsDirectory();
    final file = File(p.join(docs.path, 'today_widget_snapshot.json'));
    await file.writeAsString(jsonEncode(snapshot));
    return file;
  }

  // ---- App Meta (backup timestamp, theme, PIN hash, etc.) ----
  Future<String?> getMeta(String key) async {
    final db = await database;
    final rows = await db.query('app_meta', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setMeta(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_meta',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> removeMeta(String key) async {
    final db = await database;
    await db.delete('app_meta', where: 'key = ?', whereArgs: [key]);
  }

  // ---- Disciplines ----
  Future<List<Discipline>> loadDisciplines() async {
    final db = await database;
    final rows = await db.query('disciplines');
    return rows.map(Discipline.fromMap).toList();
  }

  Future<void> upsertDiscipline(Discipline disc) async {
    final db = await database;
    await db.insert('disciplines', disc.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteDiscipline(String id) async {
    final db = await database;
    await db.delete('disciplines', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Classes ----
  Future<List<CoachClass>> loadClasses() async {
    final db = await database;
    final rows = await db.query('classes');
    return rows.map(CoachClass.fromMap).toList();
  }

  Future<void> upsertClass(CoachClass cls) async {
    final db = await database;
    await db.insert('classes', cls.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteClass(String id) async {
    final db = await database;
    await db.delete('classes', where: 'id = ?', whereArgs: [id]);
    await db.delete('sessions', where: 'class_id = ?', whereArgs: [id]);
  }

  // ---- Sessions ----
  Future<List<ClassSession>> loadSessions() async {
    final db = await database;
    final rows = await db.query('sessions');
    return rows.map(ClassSession.fromMap).toList();
  }

  Future<void> upsertSession(ClassSession session) async {
    final db = await database;
    await db.insert('sessions', session.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteSession(String id) async {
    final db = await database;
    await db.delete('sessions', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Custom Holidays ----
  Future<Map<String, String>> loadCustomHolidays() async {
    final db = await database;
    final rows = await db.query('custom_holidays');
    final map = <String, String>{};
    for (final r in rows) {
      map[r['date_key'] as String] = r['reason'] as String;
    }
    return map;
  }

  Future<void> setCustomHoliday(String dateKey, String? reason) async {
    final db = await database;
    if (reason == null) {
      await db.delete('custom_holidays', where: 'date_key = ?', whereArgs: [dateKey]);
    } else {
      await db.insert(
        'custom_holidays',
        {'date_key': dateKey, 'reason': reason},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  // ---- Posters ----
  Future<List<WorkoutPoster>> loadPosters() async {
    final db = await database;
    final rows = await db.query('posters', orderBy: 'created_at DESC');
    return rows.map(WorkoutPoster.fromMap).toList();
  }

  Future<void> upsertPoster(WorkoutPoster poster) async {
    final db = await database;
    await db.insert('posters', poster.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deletePoster(WorkoutPoster poster, {bool deleteFile = false}) async {
    final db = await database;
    await db.delete('posters', where: 'id = ?', whereArgs: [poster.id]);
    if (deleteFile) {
      final file = File(poster.filePath);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  // ---- Training Packs ----
  Future<List<TrainingPack>> loadTrainingPacks() async {
    final db = await database;
    final rows = await db.query('training_packs');
    return rows.map(TrainingPack.fromMap).toList();
  }

  Future<void> upsertTrainingPack(TrainingPack pack) async {
    final db = await database;
    await db.insert('training_packs', pack.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteTrainingPack(String id) async {
    final db = await database;
    await db.delete('training_packs', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Week Templates ----
  Future<List<WeekTemplate>> loadWeekTemplates() async {
    final db = await database;
    final rows = await db.query('week_templates');
    return rows.map(WeekTemplate.fromMap).toList();
  }

  Future<void> upsertWeekTemplate(WeekTemplate tpl) async {
    final db = await database;
    await db.insert('week_templates', tpl.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteWeekTemplate(String id) async {
    final db = await database;
    await db.delete('week_templates', where: 'id = ?', whereArgs: [id]);
  }

  // ---- PR Records (#26) ----
  Future<List<PrRecord>> loadPrRecords() async {
    final db = await database;
    final rows = await db.query('pr_records', orderBy: 'date_key DESC');
    return rows.map(PrRecord.fromMap).toList();
  }

  Future<void> upsertPrRecord(PrRecord record) async {
    final db = await database;
    await db.insert('pr_records', record.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deletePrRecord(String id) async {
    final db = await database;
    await db.delete('pr_records', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Tuition Records (#32) ----
  Future<List<TuitionRecord>> loadTuitionRecords() async {
    final db = await database;
    final rows = await db.query('tuition_records', orderBy: 'due_date_key ASC');
    return rows.map(TuitionRecord.fromMap).toList();
  }

  Future<void> upsertTuitionRecord(TuitionRecord record) async {
    final db = await database;
    await db.insert('tuition_records', record.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteTuitionRecord(String id) async {
    final db = await database;
    await db.delete('tuition_records', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Member Profiles (#46) ----
  Future<List<MemberProfile>> loadMemberProfiles() async {
    final db = await database;
    final rows = await db.query('member_profiles', orderBy: 'name ASC');
    return rows.map(MemberProfile.fromMap).toList();
  }

  Future<void> upsertMemberProfile(MemberProfile profile) async {
    final db = await database;
    await db.insert('member_profiles', profile.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteMemberProfile(String id) async {
    final db = await database;
    await db.delete('member_profiles', where: 'id = ?', whereArgs: [id]);
  }

  // ---- Equipment Inventory (#54) ----
  Future<List<EquipmentItem>> loadEquipmentInventory() async {
    final db = await database;
    final rows = await db.query('equipment_inventory');
    if (rows.isEmpty) {
      final seed = EquipmentItem.defaultSeed();
      for (final eq in seed) {
        await db.insert('equipment_inventory', eq.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
      return seed;
    }
    return rows.map(EquipmentItem.fromMap).toList();
  }

  Future<void> upsertEquipmentItem(EquipmentItem item) async {
    final db = await database;
    await db.insert('equipment_inventory', item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---- Program Change Logs (#59) ----
  Future<List<ProgramChangeLog>> loadProgramChangeLogs() async {
    final db = await database;
    final rows = await db.query('program_change_logs', orderBy: 'created_at DESC', limit: 200);
    return rows.map(ProgramChangeLog.fromMap).toList();
  }

  Future<void> insertProgramChangeLog(ProgramChangeLog log) async {
    final db = await database;
    await db.insert('program_change_logs', log.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---- Backup & Restore (JSON + base64 images) ----
  Future<File> exportBackupJsonFile({
    required List<Discipline> disciplines,
    required List<CoachClass> classes,
    required List<ClassSession> sessions,
    required Map<String, String> customHolidays,
    required List<WorkoutPoster> posters,
    required List<TrainingPack> trainingPacks,
    required List<WeekTemplate> weekTemplates,
    required List<PrRecord> prRecords,
    required List<TuitionRecord> tuitionRecords,
    List<MemberProfile> memberProfiles = const [],
    List<EquipmentItem> equipmentInventory = const [],
    List<ProgramChangeLog> changeLogs = const [],
  }) async {
    final posterPayloads = <Map<String, dynamic>>[];
    for (final poster in posters) {
      String? b64;
      final f = File(poster.filePath);
      if (await f.exists()) {
        final bytes = await f.readAsBytes();
        b64 = base64Encode(bytes);
      }
      posterPayloads.add(poster.toJson(base64Data: b64));
    }

    final payload = {
      'app': 'AliAsadiCoachFlutter',
      'version': 4,
      'exportedAt': DateTime.now().toIso8601String(),
      'disciplines': disciplines.map((d) => d.toJson()).toList(),
      'classes': classes.map((c) => c.toJson()).toList(),
      'sessions': sessions.map((s) => s.toJson()).toList(),
      'customHolidays': customHolidays,
      'posters': posterPayloads,
      'trainingPacks': trainingPacks.map((t) => t.toJson()).toList(),
      'weekTemplates': weekTemplates.map((w) => w.toJson()).toList(),
      'prRecords': prRecords.map((r) => r.toJson()).toList(),
      'tuitionRecords': tuitionRecords.map((t) => t.toJson()).toList(),
      'memberProfiles': memberProfiles.map((m) => m.toJson()).toList(),
      'equipmentInventory': equipmentInventory.map((e) => e.toJson()).toList(),
      'changeLogs': changeLogs.map((l) => l.toJson()).toList(),
    };

    final now = DateTime.now();
    final stamp =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}-${now.minute.toString().padLeft(2, '0')}-${now.second.toString().padLeft(2, '0')}';
    final fileName = 'growfit_backup_$stamp.json';
    final encoded = jsonEncode(payload);

    final backupsDir = await _backupsDir;
    final snapshotFile = File(p.join(backupsDir.path, fileName));
    await snapshotFile.writeAsString(encoded);
    await setMeta('last_backup_at', now.toIso8601String());
    return snapshotFile;
  }

  Future<Directory> get _backupsDir async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'backups'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<List<LocalBackupInfo>> listLocalBackups() async {
    final dir = await _backupsDir;
    final entities = await dir.list().toList();
    final items = <LocalBackupInfo>[];
    for (final e in entities) {
      if (e is File && e.path.toLowerCase().endsWith('.json')) {
        final stat = await e.stat();
        items.add(
          LocalBackupInfo(
            name: p.basename(e.path),
            path: e.path,
            sizeBytes: stat.size,
            modifiedAt: stat.modified,
          ),
        );
      }
    }
    items.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return items;
  }

  Future<String> readLocalBackupJson(String filePath) async {
    final dir = await _backupsDir;
    final normalizedDir = p.normalize(dir.path);
    final normalizedFile = p.normalize(filePath);
    if (!p.isWithin(normalizedDir, normalizedFile)) {
      throw const FormatException('مسیر فایل بکاپ نامعتبر است.');
    }
    return File(normalizedFile).readAsString();
  }

  Future<void> deleteLocalBackup(String filePath) async {
    final dir = await _backupsDir;
    final normalizedDir = p.normalize(dir.path);
    final normalizedFile = p.normalize(filePath);
    if (!p.isWithin(normalizedDir, normalizedFile)) {
      throw const FormatException('مسیر فایل بکاپ نامعتبر است.');
    }
    final f = File(normalizedFile);
    if (await f.exists()) {
      await f.delete();
    }
  }

  Future<void> importBackupJson(String rawJson) async {
    final rawDecoded = jsonDecode(rawJson);
    if (rawDecoded is! Map<String, dynamic> || rawDecoded['classes'] is! List || rawDecoded['sessions'] is! List) {
      throw const FormatException('فایل پشتیبان نامعتبر است؛ داده‌های فعلی دست‌نخورده ماندند.');
    }
    final decoded = rawDecoded;
    final db = await database;
    final dir = await _postersDir;

    await db.transaction((txn) async {
      await txn.delete('disciplines');
      await txn.delete('classes');
      await txn.delete('sessions');
      await txn.delete('custom_holidays');
      await txn.delete('posters');
      await txn.delete('training_packs');
      await txn.delete('week_templates');
      await txn.delete('pr_records');
      await txn.delete('tuition_records');

      for (final d in (decoded['disciplines'] as List? ?? [])) {
        await txn.insert('disciplines', Discipline.fromMap(Map<String, dynamic>.from(d as Map)).toMap());
      }
      for (final c in (decoded['classes'] as List? ?? [])) {
        await txn.insert('classes', CoachClass.fromJson(Map<String, dynamic>.from(c as Map)).toMap());
      }
      for (final s in (decoded['sessions'] as List? ?? [])) {
        await txn.insert('sessions', ClassSession.fromJson(Map<String, dynamic>.from(s as Map)).toMap());
      }
      for (final tp in (decoded['trainingPacks'] as List? ?? [])) {
        await txn.insert('training_packs', TrainingPack.fromJson(Map<String, dynamic>.from(tp as Map)).toMap());
      }
      for (final wt in (decoded['weekTemplates'] as List? ?? [])) {
        await txn.insert('week_templates', WeekTemplate.fromJson(Map<String, dynamic>.from(wt as Map)).toMap());
      }
      for (final pr in (decoded['prRecords'] as List? ?? [])) {
        await txn.insert('pr_records', PrRecord.fromJson(Map<String, dynamic>.from(pr as Map)).toMap());
      }
      for (final tr in (decoded['tuitionRecords'] as List? ?? [])) {
        await txn.insert('tuition_records', TuitionRecord.fromJson(Map<String, dynamic>.from(tr as Map)).toMap());
      }
      if (decoded['memberProfiles'] is List) {
        await txn.delete('member_profiles');
        for (final mp in (decoded['memberProfiles'] as List)) {
          await txn.insert('member_profiles', MemberProfile.fromJson(Map<String, dynamic>.from(mp as Map)).toMap());
        }
      }
      if (decoded['equipmentInventory'] is List) {
        await txn.delete('equipment_inventory');
        for (final eq in (decoded['equipmentInventory'] as List)) {
          await txn.insert('equipment_inventory', EquipmentItem.fromJson(Map<String, dynamic>.from(eq as Map)).toMap());
        }
      }
      if (decoded['changeLogs'] is List) {
        await txn.delete('program_change_logs');
        for (final cl in (decoded['changeLogs'] as List)) {
          await txn.insert('program_change_logs', ProgramChangeLog.fromJson(Map<String, dynamic>.from(cl as Map)).toMap());
        }
      }
      final hols = Map<String, dynamic>.from((decoded['customHolidays'] as Map?) ?? {});
      for (final entry in hols.entries) {
        await txn.insert('custom_holidays', {'date_key': entry.key, 'reason': entry.value.toString()});
      }
    });

    for (final rawPoster in (decoded['posters'] as List? ?? [])) {
      final map = Map<String, dynamic>.from(rawPoster as Map);
      final rawId = (map['id'] ?? '').toString();
      final id = rawId.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '');
      if (id.isEmpty) continue;
      final b64 = map['base64Data'] as String?;
      String filePath = '';
      if (b64 != null && b64.isNotEmpty) {
        final target = File(p.join(dir.path, '$id.jpg'));
        await target.writeAsBytes(base64Decode(b64));
        filePath = target.path;
      }
      final poster = WorkoutPoster(
        id: id,
        title: (map['title'] as String?) ?? 'پوستر تمرینی',
        disciplineId: (map['disciplineId'] as String?) ?? '',
        substyle: (map['substyle'] as String?) ?? '',
        targetGroup: (map['targetGroup'] as String?) ?? '',
        ageGroup: (map['ageGroup'] as String?) ?? '',
        difficulty: (map['difficulty'] as String?) ?? '',
        tags: (map['tags'] as String?) ?? '',
        filePath: filePath,
        createdAt: (map['createdAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
        usageCount: (map['usageCount'] as int?) ?? 0,
        lastUsedDateKey: (map['lastUsedDateKey'] as String?) ?? '',
        isArchived: (map['isArchived'] as bool?) ?? false,
      );
      await upsertPoster(poster);
    }
  }
}

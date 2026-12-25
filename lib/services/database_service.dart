import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/class_session.dart';
import '../models/coach_class.dart';
import '../models/discipline.dart';
import '../models/workout_poster.dart';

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
      version: 1,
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
            group_posters_json TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE posters (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            discipline_id TEXT NOT NULL,
            substyle TEXT NOT NULL,
            target_group TEXT NOT NULL,
            tags TEXT NOT NULL,
            file_path TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE custom_holidays (
            date_key TEXT PRIMARY KEY,
            reason TEXT NOT NULL
          )
        ''');
        // Seed initial Persian taxonomy
        for (final disc in Discipline.defaultSeed()) {
          await db.insert('disciplines', disc.toMap());
        }
      },
    );
    return _db!;
  }

  Future<Directory> get _postersDir async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'workout_posters'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// کپی دائمی تصویر انتخاب‌شده از گالری/دوربین به حافظه داخلی اپلیکیشن
  Future<String> copyImagePermanently(String sourcePath, String posterId) async {
    final dir = await _postersDir;
    final ext = p.extension(sourcePath).isNotEmpty ? p.extension(sourcePath) : '.jpg';
    final dest = p.join(dir.path, '$posterId$ext');
    await File(sourcePath).copy(dest);
    return dest;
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

  Future<void> deletePoster(WorkoutPoster poster) async {
    final db = await database;
    await db.delete('posters', where: 'id = ?', whereArgs: [poster.id]);
    final file = File(poster.filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  // ---- Backup & Restore (JSON + base64 images) ----
  Future<File> exportBackupJsonFile({
    required List<Discipline> disciplines,
    required List<CoachClass> classes,
    required List<ClassSession> sessions,
    required Map<String, String> customHolidays,
    required List<WorkoutPoster> posters,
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
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'disciplines': disciplines.map((d) => d.toJson()).toList(),
      'classes': classes.map((c) => c.toJson()).toList(),
      'sessions': sessions.map((s) => s.toJson()).toList(),
      'customHolidays': customHolidays,
      'posters': posterPayloads,
    };

    final tmpDir = await getTemporaryDirectory();
    final file = File(p.join(tmpDir.path, 'ali_asadi_backup.json'));
    await file.writeAsString(jsonEncode(payload));
    return file;
  }

  Future<void> importBackupJson(String rawJson) async {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final db = await database;
    final dir = await _postersDir;

    await db.transaction((txn) async {
      await txn.delete('disciplines');
      await txn.delete('classes');
      await txn.delete('sessions');
      await txn.delete('custom_holidays');
      await txn.delete('posters');

      for (final d in (decoded['disciplines'] as List? ?? [])) {
        await txn.insert('disciplines', Discipline.fromMap(Map<String, dynamic>.from(d as Map)).toMap());
      }
      for (final c in (decoded['classes'] as List? ?? [])) {
        await txn.insert('classes', CoachClass.fromJson(Map<String, dynamic>.from(c as Map)).toMap());
      }
      for (final s in (decoded['sessions'] as List? ?? [])) {
        await txn.insert('sessions', ClassSession.fromJson(Map<String, dynamic>.from(s as Map)).toMap());
      }
      final hols = Map<String, dynamic>.from((decoded['customHolidays'] as Map?) ?? {});
      for (final entry in hols.entries) {
        await txn.insert('custom_holidays', {'date_key': entry.key, 'reason': entry.value.toString()});
      }
    });

    for (final rawPoster in (decoded['posters'] as List? ?? [])) {
      final map = Map<String, dynamic>.from(rawPoster as Map);
      final id = map['id'] as String;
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
        tags: (map['tags'] as String?) ?? '',
        filePath: filePath,
        createdAt: (map['createdAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
      );
      await upsertPoster(poster);
    }
  }
}

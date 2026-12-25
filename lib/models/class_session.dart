import 'dart:convert';

class ClassSession {
  final String id;
  String dateKey; // YYYY-MM-DD (Jalali) — mutable for quick reschedule (#28)
  final String classId;
  bool completed;
  String postNote;
  String? rangeType;
  Map<String, List<String>> groupPosters;
  Map<String, bool> groupCompleted;
  Map<String, List<Map<String, String>>> groupNoteHistory;
  Map<String, List<String>> groupAttendance;
  List<String> equipmentChecked; // #29 Pre-class equipment checklist
  int actualMinutes; // #43 Real logged duration (0 = not logged)

  ClassSession({
    required this.id,
    required this.dateKey,
    required this.classId,
    this.completed = false,
    this.postNote = '',
    this.rangeType,
    Map<String, List<String>>? groupPosters,
    Map<String, bool>? groupCompleted,
    Map<String, List<Map<String, String>>>? groupNoteHistory,
    Map<String, List<String>>? groupAttendance,
    List<String>? equipmentChecked,
    this.actualMinutes = 0,
  })  : groupPosters = groupPosters ?? {},
        groupCompleted = groupCompleted ?? {},
        groupNoteHistory = groupNoteHistory ?? {},
        groupAttendance = groupAttendance ?? {},
        equipmentChecked = equipmentChecked ?? [];

  int get totalPostersCount {
    int count = 0;
    for (final list in groupPosters.values) {
      count += list.length;
    }
    return count;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'date_key': dateKey,
        'class_id': classId,
        'completed': completed ? 1 : 0,
        'post_note': postNote,
        'range_type': rangeType ?? '',
        'group_posters_json': jsonEncode(groupPosters),
        'group_completed_json': jsonEncode(groupCompleted),
        'group_notes_json': jsonEncode(groupNoteHistory),
        'group_attendance_json': jsonEncode(groupAttendance),
        'equipment_checked_json': jsonEncode(equipmentChecked),
        'actual_minutes': actualMinutes,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateKey': dateKey,
        'classId': classId,
        'completed': completed,
        'postNote': postNote,
        'rangeType': rangeType,
        'groupPosters': groupPosters,
        'groupCompleted': groupCompleted,
        'groupNoteHistory': groupNoteHistory,
        'groupAttendance': groupAttendance,
        'equipmentChecked': equipmentChecked,
        'actualMinutes': actualMinutes,
      };

  factory ClassSession.fromMap(Map<String, dynamic> map) {
    final rt = (map['range_type'] as String?) ?? '';
    final eqRaw = (map['equipment_checked_json'] as String?) ?? '[]';
    return ClassSession(
      id: map['id'] as String,
      dateKey: map['date_key'] as String,
      classId: map['class_id'] as String,
      completed: (map['completed'] as int? ?? 0) == 1,
      postNote: (map['post_note'] as String?) ?? '',
      rangeType: rt.isEmpty ? null : rt,
      groupPosters: _decodeListMap(map['group_posters_json'] as String?),
      groupCompleted: _decodeBoolMap(map['group_completed_json'] as String?),
      groupNoteHistory: _decodeNoteHistoryMap(map['group_notes_json'] as String?),
      groupAttendance: _decodeListMap(map['group_attendance_json'] as String?),
      equipmentChecked: List<String>.from(jsonDecode(eqRaw) as List),
      actualMinutes: (map['actual_minutes'] as int?) ?? 0,
    );
  }

  factory ClassSession.fromJson(Map<String, dynamic> json) {
    final gp = <String, List<String>>{};
    ((json['groupPosters'] as Map?) ?? {}).forEach((k, v) {
      gp[k.toString()] = List<String>.from(v as List);
    });
    final gc = <String, bool>{};
    ((json['groupCompleted'] as Map?) ?? {}).forEach((k, v) {
      gc[k.toString()] = v == true;
    });
    final gn = <String, List<Map<String, String>>>{};
    ((json['groupNoteHistory'] as Map?) ?? {}).forEach((k, v) {
      gn[k.toString()] = (v as List)
          .map((e) => Map<String, String>.from(
                (e as Map).map((ek, ev) => MapEntry(ek.toString(), ev.toString())),
              ))
          .toList();
    });
    final ga = <String, List<String>>{};
    ((json['groupAttendance'] as Map?) ?? {}).forEach((k, v) {
      ga[k.toString()] = List<String>.from(v as List);
    });
    return ClassSession(
      id: json['id'] as String,
      dateKey: json['dateKey'] as String,
      classId: json['classId'] as String,
      completed: (json['completed'] as bool?) ?? false,
      postNote: (json['postNote'] as String?) ?? '',
      rangeType: json['rangeType'] as String?,
      groupPosters: gp,
      groupCompleted: gc,
      groupNoteHistory: gn,
      groupAttendance: ga,
      equipmentChecked: List<String>.from((json['equipmentChecked'] as List?) ?? []),
      actualMinutes: (json['actualMinutes'] as int?) ?? 0,
    );
  }

  static Map<String, List<String>> _decodeListMap(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final out = <String, List<String>>{};
    decoded.forEach((k, v) => out[k] = List<String>.from(v as List));
    return out;
  }

  static Map<String, bool> _decodeBoolMap(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final out = <String, bool>{};
    decoded.forEach((k, v) => out[k] = v == true);
    return out;
  }

  static Map<String, List<Map<String, String>>> _decodeNoteHistoryMap(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final out = <String, List<Map<String, String>>>{};
    decoded.forEach((k, v) {
      out[k] = (v as List)
          .map((e) => Map<String, String>.from(
                (e as Map).map((ek, ev) => MapEntry(ek.toString(), ev.toString())),
              ))
          .toList();
    });
    return out;
  }
}

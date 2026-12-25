import 'dart:convert';

class ClassSession {
  final String id;
  final String dateKey; // YYYY-MM-DD (Jalali)
  final String classId;
  bool completed;
  String postNote;
  // groupId -> List<posterId>
  Map<String, List<String>> groupPosters;

  ClassSession({
    required this.id,
    required this.dateKey,
    required this.classId,
    this.completed = false,
    this.postNote = '',
    Map<String, List<String>>? groupPosters,
  }) : groupPosters = groupPosters ?? {};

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
        'group_posters_json': jsonEncode(groupPosters),
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateKey': dateKey,
        'classId': classId,
        'completed': completed,
        'postNote': postNote,
        'groupPosters': groupPosters,
      };

  factory ClassSession.fromMap(Map<String, dynamic> map) {
    final raw = map['group_posters_json'] as String? ?? '{}';
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final gp = <String, List<String>>{};
    decoded.forEach((k, v) {
      gp[k] = List<String>.from(v as List);
    });
    return ClassSession(
      id: map['id'] as String,
      dateKey: map['date_key'] as String,
      classId: map['class_id'] as String,
      completed: (map['completed'] as int? ?? 0) == 1,
      postNote: (map['post_note'] as String?) ?? '',
      groupPosters: gp,
    );
  }

  factory ClassSession.fromJson(Map<String, dynamic> json) {
    final raw = (json['groupPosters'] as Map?) ?? {};
    final gp = <String, List<String>>{};
    raw.forEach((k, v) {
      gp[k.toString()] = List<String>.from(v as List);
    });
    return ClassSession(
      id: json['id'] as String,
      dateKey: json['dateKey'] as String,
      classId: json['classId'] as String,
      completed: (json['completed'] as bool?) ?? false,
      postNote: (json['postNote'] as String?) ?? '',
      groupPosters: gp,
    );
  }
}

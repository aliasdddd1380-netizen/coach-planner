import 'dart:convert';

class ClassGroup {
  final String id;
  String name;
  String note;

  ClassGroup({
    required this.id,
    required this.name,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'note': note,
      };

  factory ClassGroup.fromJson(Map<String, dynamic> json) => ClassGroup(
        id: json['id'] as String,
        name: json['name'] as String,
        note: (json['note'] as String?) ?? '',
      );

  ClassGroup copyWith({String? name, String? note}) => ClassGroup(
        id: id,
        name: name ?? this.name,
        note: note ?? this.note,
      );
}

class CoachClass {
  final String id;
  final String name;
  final String startTime; // HH:mm
  final String endTime;   // HH:mm
  final int leadMinutes;
  final String reminderNote;
  final List<ClassGroup> groups;

  CoachClass({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    this.leadMinutes = 30,
    this.reminderNote = '',
    required this.groups,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'start_time': startTime,
        'end_time': endTime,
        'lead_minutes': leadMinutes,
        'reminder_note': reminderNote,
        'groups_json': jsonEncode(groups.map((g) => g.toJson()).toList()),
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'startTime': startTime,
        'endTime': endTime,
        'leadMinutes': leadMinutes,
        'reminderNote': reminderNote,
        'groups': groups.map((g) => g.toJson()).toList(),
      };

  factory CoachClass.fromMap(Map<String, dynamic> map) {
    final rawGroups = map['groups_json'] as String? ?? '[]';
    final parsed = (jsonDecode(rawGroups) as List)
        .map((e) => ClassGroup.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return CoachClass(
      id: map['id'] as String,
      name: map['name'] as String,
      startTime: (map['start_time'] as String?) ?? '08:00',
      endTime: (map['end_time'] as String?) ?? '09:00',
      leadMinutes: (map['lead_minutes'] as int?) ?? 30,
      reminderNote: (map['reminder_note'] as String?) ?? '',
      groups: parsed,
    );
  }

  factory CoachClass.fromJson(Map<String, dynamic> json) {
    final rawGroups = (json['groups'] as List?) ?? [];
    return CoachClass(
      id: json['id'] as String,
      name: json['name'] as String,
      startTime: (json['startTime'] as String?) ?? '08:00',
      endTime: (json['endTime'] as String?) ?? '09:00',
      leadMinutes: (json['leadMinutes'] as int?) ?? 30,
      reminderNote: (json['reminderNote'] as String?) ?? '',
      groups: rawGroups
          .map((e) => ClassGroup.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

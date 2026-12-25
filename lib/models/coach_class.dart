import 'dart:convert';

class ClassGroup {
  final String id;
  String name;
  String note;
  String injuryNote; // #30 Injury / mobility limitation banner
  List<String> members;

  ClassGroup({
    required this.id,
    required this.name,
    this.note = '',
    this.injuryNote = '',
    List<String>? members,
  }) : members = members ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'note': note,
        'injuryNote': injuryNote,
        'members': members,
      };

  factory ClassGroup.fromJson(Map<String, dynamic> json) => ClassGroup(
        id: json['id'] as String,
        name: json['name'] as String,
        note: (json['note'] as String?) ?? '',
        injuryNote: (json['injuryNote'] as String?) ?? '',
        members: json['members'] is List
            ? List<String>.from(json['members'] as List)
            : [],
      );

  ClassGroup copyWith({
    String? name,
    String? note,
    String? injuryNote,
    List<String>? members,
  }) =>
      ClassGroup(
        id: id,
        name: name ?? this.name,
        note: note ?? this.note,
        injuryNote: injuryNote ?? this.injuryNote,
        members: members ?? List<String>.from(this.members),
      );
}

class CoachClass {
  final String id;
  final String name;
  final String startTime; // HH:mm
  final String endTime; // HH:mm
  final int leadMinutes;
  final String reminderNote;
  final String glowColorKey; // #22 indigo | cyan | amber | emerald | rose | violet
  final String warmupNote; // #44
  final String cooldownNote; // #44
  final List<ClassGroup> groups;

  CoachClass({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    this.leadMinutes = 30,
    this.reminderNote = '',
    this.glowColorKey = 'indigo',
    this.warmupNote = '',
    this.cooldownNote = '',
    required this.groups,
  });

  int get startMinutesOfDay {
    final parts = startTime.split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '8') ?? 8;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    return h * 60 + m;
  }

  int get endMinutesOfDay {
    final parts = endTime.split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '9') ?? 9;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    return h * 60 + m;
  }

  bool overlapsWith(CoachClass other) {
    return startMinutesOfDay < other.endMinutesOfDay &&
        other.startMinutesOfDay < endMinutesOfDay;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'start_time': startTime,
        'end_time': endTime,
        'lead_minutes': leadMinutes,
        'reminder_note': reminderNote,
        'glow_color_key': glowColorKey,
        'warmup_note': warmupNote,
        'cooldown_note': cooldownNote,
        'groups_json': jsonEncode(groups.map((g) => g.toJson()).toList()),
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'startTime': startTime,
        'endTime': endTime,
        'leadMinutes': leadMinutes,
        'reminderNote': reminderNote,
        'glowColorKey': glowColorKey,
        'warmupNote': warmupNote,
        'cooldownNote': cooldownNote,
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
      glowColorKey: (map['glow_color_key'] as String?) ?? 'indigo',
      warmupNote: (map['warmup_note'] as String?) ?? '',
      cooldownNote: (map['cooldown_note'] as String?) ?? '',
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
      glowColorKey: (json['glowColorKey'] as String?) ?? 'indigo',
      warmupNote: (json['warmupNote'] as String?) ?? '',
      cooldownNote: (json['cooldownNote'] as String?) ?? '',
      groups: rawGroups
          .map((e) => ClassGroup.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

import 'dart:convert';

class WeekTemplateEntry {
  final String classId;
  final Map<String, List<String>> groupPosters;

  WeekTemplateEntry({
    required this.classId,
    required this.groupPosters,
  });

  Map<String, dynamic> toJson() => {
        'classId': classId,
        'groupPosters': groupPosters,
      };

  factory WeekTemplateEntry.fromJson(Map<String, dynamic> json) {
    final gp = <String, List<String>>{};
    ((json['groupPosters'] as Map?) ?? {}).forEach((k, v) {
      gp[k.toString()] = List<String>.from(v as List);
    });
    return WeekTemplateEntry(
      classId: json['classId'] as String,
      groupPosters: gp,
    );
  }
}

class WeekTemplate {
  final String id;
  final String name;
  // Iranian weekday index (0=Sat..6=Fri) -> entries
  final Map<int, List<WeekTemplateEntry>> days;

  WeekTemplate({
    required this.id,
    required this.name,
    required this.days,
  });

  int get totalEntries {
    int n = 0;
    for (final list in days.values) {
      n += list.length;
    }
    return n;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'days_json': jsonEncode(
          days.map((k, v) => MapEntry(k.toString(), v.map((e) => e.toJson()).toList())),
        ),
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'days': days.map((k, v) => MapEntry(k.toString(), v.map((e) => e.toJson()).toList())),
      };

  factory WeekTemplate.fromMap(Map<String, dynamic> map) {
    final raw = (map['days_json'] as String?) ?? '{}';
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final daysMap = <int, List<WeekTemplateEntry>>{};
    decoded.forEach((k, v) {
      final day = int.tryParse(k);
      if (day == null) return;
      daysMap[day] = (v as List)
          .map((e) => WeekTemplateEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    });
    return WeekTemplate(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? 'قالب هفتگی',
      days: daysMap,
    );
  }

  factory WeekTemplate.fromJson(Map<String, dynamic> json) {
    final decoded = (json['days'] as Map?) ?? {};
    final daysMap = <int, List<WeekTemplateEntry>>{};
    decoded.forEach((k, v) {
      final day = int.tryParse(k.toString());
      if (day == null) return;
      daysMap[day] = (v as List)
          .map((e) => WeekTemplateEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    });
    return WeekTemplate(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? 'قالب هفتگی',
      days: daysMap,
    );
  }
}

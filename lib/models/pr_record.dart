class PrRecord {
  final String id;
  final String classId;
  final String groupId;
  final String metric; // e.g., Cindy, Max Pull-ups, Squat
  final double value;
  final String unit;   // e.g., round, rep, kg
  final String dateKey;
  final String note;

  PrRecord({
    required this.id,
    required this.classId,
    required this.groupId,
    required this.metric,
    required this.value,
    this.unit = 'تکرار',
    required this.dateKey,
    this.note = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'class_id': classId,
        'group_id': groupId,
        'metric': metric,
        'value': value,
        'unit': unit,
        'date_key': dateKey,
        'note': note,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'classId': classId,
        'groupId': groupId,
        'metric': metric,
        'value': value,
        'unit': unit,
        'dateKey': dateKey,
        'note': note,
      };

  factory PrRecord.fromMap(Map<String, dynamic> map) => PrRecord(
        id: map['id'] as String,
        classId: (map['class_id'] as String?) ?? '',
        groupId: (map['group_id'] as String?) ?? '',
        metric: (map['metric'] as String?) ?? '',
        value: (map['value'] as num?)?.toDouble() ?? 0.0,
        unit: (map['unit'] as String?) ?? 'تکرار',
        dateKey: (map['date_key'] as String?) ?? '',
        note: (map['note'] as String?) ?? '',
      );

  factory PrRecord.fromJson(Map<String, dynamic> json) => PrRecord(
        id: json['id'] as String,
        classId: (json['classId'] as String?) ?? '',
        groupId: (json['groupId'] as String?) ?? '',
        metric: (json['metric'] as String?) ?? '',
        value: (json['value'] as num?)?.toDouble() ?? 0.0,
        unit: (json['unit'] as String?) ?? 'تکرار',
        dateKey: (json['dateKey'] as String?) ?? '',
        note: (json['note'] as String?) ?? '',
      );
}

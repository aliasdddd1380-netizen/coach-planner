/// #46 Short Member Profile
class MemberProfile {
  final String id;
  final String name;
  final String classId;
  final String groupId;
  final String age;
  final String history;
  final String goal;
  final String emergencyContact;

  MemberProfile({
    required this.id,
    required this.name,
    this.classId = '',
    this.groupId = '',
    this.age = '',
    this.history = '',
    this.goal = '',
    this.emergencyContact = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'class_id': classId,
        'group_id': groupId,
        'age': age,
        'history': history,
        'goal': goal,
        'emergency_contact': emergencyContact,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'classId': classId,
        'groupId': groupId,
        'age': age,
        'history': history,
        'goal': goal,
        'emergencyContact': emergencyContact,
      };

  factory MemberProfile.fromMap(Map<String, dynamic> map) => MemberProfile(
        id: map['id'] as String,
        name: (map['name'] as String?) ?? '',
        classId: (map['class_id'] as String?) ?? '',
        groupId: (map['group_id'] as String?) ?? '',
        age: (map['age'] as String?) ?? '',
        history: (map['history'] as String?) ?? '',
        goal: (map['goal'] as String?) ?? '',
        emergencyContact: (map['emergency_contact'] as String?) ?? '',
      );

  factory MemberProfile.fromJson(Map<String, dynamic> json) => MemberProfile(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? '',
        classId: (json['classId'] as String?) ?? '',
        groupId: (json['groupId'] as String?) ?? '',
        age: (json['age'] as String?) ?? '',
        history: (json['history'] as String?) ?? '',
        goal: (json['goal'] as String?) ?? '',
        emergencyContact: (json['emergencyContact'] as String?) ?? '',
      );
}

/// #54 Gym Equipment Health & Inventory Tracker
class EquipmentItem {
  final String id;
  final String name;
  String status; // 'ok' | 'replace'
  String note;

  EquipmentItem({
    required this.id,
    required this.name,
    this.status = 'ok',
    this.note = '',
  });

  bool get needsReplacement => status == 'replace';

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'status': status,
        'note': note,
      };

  Map<String, dynamic> toJson() => toMap();

  factory EquipmentItem.fromMap(Map<String, dynamic> map) => EquipmentItem(
        id: map['id'] as String,
        name: (map['name'] as String?) ?? '',
        status: (map['status'] as String?) ?? 'ok',
        note: (map['note'] as String?) ?? '',
      );

  factory EquipmentItem.fromJson(Map<String, dynamic> json) =>
      EquipmentItem.fromMap(json);

  /// Pre-seeded with Coach Ali Asadi's exact 18 confirmed gym items
  static List<EquipmentItem> defaultSeed() {
    const items = [
      'دمبل',
      'پلیت',
      'کتل‌بل',
      'هالتر',
      'بنچ پرس',
      'بنچ',
      'میله دیپ',
      'بتل‌روپ',
      'تی‌آرایکس',
      'کش پیلاتس',
      'کش مینی‌لوپ',
      'طناب',
      'میله بارفیکس',
      'پاورباند سالم',
      'باکس پرش',
      'حلقه چابکی',
      'لدر',
      'مانع یا کنز',
    ];
    return List.generate(items.length, (i) {
      final name = items[i];
      final isBand = name == 'پاورباند سالم';
      return EquipmentItem(
        id: 'eq_${i + 1}',
        name: name,
        status: isBand ? 'replace' : 'ok',
        note: isBand ? '۲ تا پاره شده' : '',
      );
    });
  }
}

/// #59 Program Change History Log
class ProgramChangeLog {
  final String id;
  final String dateKey;
  final String classId;
  final String groupName;
  final String summary;
  final int createdAt;

  ProgramChangeLog({
    required this.id,
    required this.dateKey,
    this.classId = '',
    this.groupName = '',
    required this.summary,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'date_key': dateKey,
        'class_id': classId,
        'group_name': groupName,
        'summary': summary,
        'created_at': createdAt,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateKey': dateKey,
        'classId': classId,
        'groupName': groupName,
        'summary': summary,
        'createdAt': createdAt,
      };

  factory ProgramChangeLog.fromMap(Map<String, dynamic> map) => ProgramChangeLog(
        id: map['id'] as String,
        dateKey: (map['date_key'] as String?) ?? '',
        classId: (map['class_id'] as String?) ?? '',
        groupName: (map['group_name'] as String?) ?? '',
        summary: (map['summary'] as String?) ?? '',
        createdAt: (map['created_at'] as int?) ?? 0,
      );

  factory ProgramChangeLog.fromJson(Map<String, dynamic> json) => ProgramChangeLog(
        id: json['id'] as String,
        dateKey: (json['dateKey'] as String?) ?? '',
        classId: (json['classId'] as String?) ?? '',
        groupName: (json['groupName'] as String?) ?? '',
        summary: (json['summary'] as String?) ?? '',
        createdAt: (json['createdAt'] as int?) ?? 0,
      );
}

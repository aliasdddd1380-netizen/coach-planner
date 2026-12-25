class WorkoutPoster {
  final String id;
  final String title;
  final String disciplineId;
  final String substyle;
  final String targetGroup;
  final String ageGroup;
  final String difficulty;
  final String tags;
  final String filePath;
  final int createdAt;
  final int usageCount;
  final String lastUsedDateKey;
  final bool isArchived; // #35 Archive toggle

  WorkoutPoster({
    required this.id,
    required this.title,
    required this.disciplineId,
    this.substyle = '',
    this.targetGroup = '',
    this.ageGroup = '',
    this.difficulty = '',
    this.tags = '',
    required this.filePath,
    required this.createdAt,
    this.usageCount = 0,
    this.lastUsedDateKey = '',
    this.isArchived = false,
  });

  WorkoutPoster copyWith({
    String? title,
    String? disciplineId,
    String? substyle,
    String? targetGroup,
    String? ageGroup,
    String? difficulty,
    String? tags,
    String? filePath,
    int? usageCount,
    String? lastUsedDateKey,
    bool? isArchived,
  }) {
    return WorkoutPoster(
      id: id,
      title: title ?? this.title,
      disciplineId: disciplineId ?? this.disciplineId,
      substyle: substyle ?? this.substyle,
      targetGroup: targetGroup ?? this.targetGroup,
      ageGroup: ageGroup ?? this.ageGroup,
      difficulty: difficulty ?? this.difficulty,
      tags: tags ?? this.tags,
      filePath: filePath ?? this.filePath,
      createdAt: createdAt,
      usageCount: usageCount ?? this.usageCount,
      lastUsedDateKey: lastUsedDateKey ?? this.lastUsedDateKey,
      isArchived: isArchived ?? this.isArchived,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'discipline_id': disciplineId,
        'substyle': substyle,
        'target_group': targetGroup,
        'age_group': ageGroup,
        'difficulty': difficulty,
        'tags': tags,
        'file_path': filePath,
        'created_at': createdAt,
        'usage_count': usageCount,
        'last_used_date_key': lastUsedDateKey,
        'is_archived': isArchived ? 1 : 0,
      };

  Map<String, dynamic> toJson({String? base64Data}) => {
        'id': id,
        'title': title,
        'disciplineId': disciplineId,
        'substyle': substyle,
        'targetGroup': targetGroup,
        'ageGroup': ageGroup,
        'difficulty': difficulty,
        'tags': tags,
        'createdAt': createdAt,
        'usageCount': usageCount,
        'lastUsedDateKey': lastUsedDateKey,
        'isArchived': isArchived,
        if (base64Data != null) 'base64Data': base64Data,
      };

  factory WorkoutPoster.fromMap(Map<String, dynamic> map) => WorkoutPoster(
        id: map['id'] as String,
        title: (map['title'] as String?) ?? 'پوستر تمرینی',
        disciplineId: (map['discipline_id'] as String?) ?? '',
        substyle: (map['substyle'] as String?) ?? '',
        targetGroup: (map['target_group'] as String?) ?? '',
        ageGroup: (map['age_group'] as String?) ?? '',
        difficulty: (map['difficulty'] as String?) ?? '',
        tags: (map['tags'] as String?) ?? '',
        filePath: (map['file_path'] as String?) ?? '',
        createdAt: (map['created_at'] as int?) ?? 0,
        usageCount: (map['usage_count'] as int?) ?? 0,
        lastUsedDateKey: (map['last_used_date_key'] as String?) ?? '',
        isArchived: (map['is_archived'] as int? ?? 0) == 1,
      );
}

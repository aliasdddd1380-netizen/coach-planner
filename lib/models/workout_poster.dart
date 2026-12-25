class WorkoutPoster {
  final String id;
  final String title;
  final String disciplineId;
  final String substyle;
  final String targetGroup;
  final String tags;
  final String filePath;
  final int createdAt;

  WorkoutPoster({
    required this.id,
    required this.title,
    required this.disciplineId,
    this.substyle = '',
    this.targetGroup = '',
    this.tags = '',
    required this.filePath,
    required this.createdAt,
  });

  WorkoutPoster copyWith({
    String? title,
    String? disciplineId,
    String? substyle,
    String? targetGroup,
    String? tags,
    String? filePath,
  }) {
    return WorkoutPoster(
      id: id,
      title: title ?? this.title,
      disciplineId: disciplineId ?? this.disciplineId,
      substyle: substyle ?? this.substyle,
      targetGroup: targetGroup ?? this.targetGroup,
      tags: tags ?? this.tags,
      filePath: filePath ?? this.filePath,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'discipline_id': disciplineId,
        'substyle': substyle,
        'target_group': targetGroup,
        'tags': tags,
        'file_path': filePath,
        'created_at': createdAt,
      };

  Map<String, dynamic> toJson({String? base64Data}) => {
        'id': id,
        'title': title,
        'disciplineId': disciplineId,
        'substyle': substyle,
        'targetGroup': targetGroup,
        'tags': tags,
        'createdAt': createdAt,
        if (base64Data != null) 'base64Data': base64Data,
      };

  factory WorkoutPoster.fromMap(Map<String, dynamic> map) => WorkoutPoster(
        id: map['id'] as String,
        title: (map['title'] as String?) ?? 'پوستر تمرینی',
        disciplineId: (map['discipline_id'] as String?) ?? '',
        substyle: (map['substyle'] as String?) ?? '',
        targetGroup: (map['target_group'] as String?) ?? '',
        tags: (map['tags'] as String?) ?? '',
        filePath: (map['file_path'] as String?) ?? '',
        createdAt: (map['created_at'] as int?) ?? 0,
      );
}

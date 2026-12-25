import 'dart:convert';

class TrainingPack {
  final String id;
  final String name;
  final String description;
  final List<String> posterIds;

  TrainingPack({
    required this.id,
    required this.name,
    this.description = '',
    required this.posterIds,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'poster_ids_json': jsonEncode(posterIds),
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'posterIds': posterIds,
      };

  factory TrainingPack.fromMap(Map<String, dynamic> map) {
    final raw = (map['poster_ids_json'] as String?) ?? '[]';
    return TrainingPack(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? 'پکیج تمرینی',
      description: (map['description'] as String?) ?? '',
      posterIds: List<String>.from(jsonDecode(raw) as List),
    );
  }

  factory TrainingPack.fromJson(Map<String, dynamic> json) => TrainingPack(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? 'پکیج تمرینی',
        description: (json['description'] as String?) ?? '',
        posterIds: List<String>.from((json['posterIds'] as List?) ?? []),
      );
}

import 'dart:convert';

class Discipline {
  final String id;
  String name;
  List<String> substyles;

  Discipline({
    required this.id,
    required this.name,
    required this.substyles,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'substyles': jsonEncode(substyles),
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'substyles': substyles,
      };

  factory Discipline.fromMap(Map<String, dynamic> map) {
    final raw = map['substyles'];
    List<String> list;
    if (raw is String) {
      list = List<String>.from(jsonDecode(raw) as List);
    } else if (raw is List) {
      list = List<String>.from(raw);
    } else {
      list = [];
    }
    return Discipline(
      id: map['id'] as String,
      name: map['name'] as String,
      substyles: list,
    );
  }

  static List<Discipline> defaultSeed() => [
        Discipline(
          id: 'disc_fitness',
          name: 'فیتنس',
          substyles: ['قدرتی', 'هوازی', 'فانکشنال', 'موبیلیتی', 'کششی'],
        ),
        Discipline(
          id: 'disc_functional',
          name: 'فانکشنال',
          substyles: ['HIIT', 'مداری', 'چابکی', 'میان‌تنه (Core)'],
        ),
        Discipline(
          id: 'disc_bodybuilding',
          name: 'بدنسازی',
          substyles: ['بالاتنه', 'پایین‌تنه', 'فول‌بادی', 'هایپرتروفی'],
        ),
        Discipline(
          id: 'disc_pilates',
          name: 'پیلاتس',
          substyles: ['مقدماتی', 'اصلاحی', 'تعادل و انعطاف'],
        ),
        Discipline(
          id: 'disc_crossfit',
          name: 'کراس‌فیت',
          substyles: ['WOD', 'استقامت', 'قدرت انفجاری'],
        ),
      ];
}

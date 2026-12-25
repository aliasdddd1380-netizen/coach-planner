class TuitionRecord {
  final String id;
  final String memberName;
  final String groupLabel;
  final int amountToman;
  final String paidDateKey;
  final String dueDateKey;
  bool isPaid;

  TuitionRecord({
    required this.id,
    required this.memberName,
    this.groupLabel = '',
    required this.amountToman,
    required this.paidDateKey,
    required this.dueDateKey,
    this.isPaid = true,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'member_name': memberName,
        'group_label': groupLabel,
        'amount_toman': amountToman,
        'paid_date_key': paidDateKey,
        'due_date_key': dueDateKey,
        'is_paid': isPaid ? 1 : 0,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'memberName': memberName,
        'groupLabel': groupLabel,
        'amountToman': amountToman,
        'paidDateKey': paidDateKey,
        'dueDateKey': dueDateKey,
        'isPaid': isPaid,
      };

  factory TuitionRecord.fromMap(Map<String, dynamic> map) => TuitionRecord(
        id: map['id'] as String,
        memberName: (map['member_name'] as String?) ?? '',
        groupLabel: (map['group_label'] as String?) ?? '',
        amountToman: (map['amount_toman'] as int?) ?? 0,
        paidDateKey: (map['paid_date_key'] as String?) ?? '',
        dueDateKey: (map['due_date_key'] as String?) ?? '',
        isPaid: (map['is_paid'] as int? ?? 1) == 1,
      );

  factory TuitionRecord.fromJson(Map<String, dynamic> json) => TuitionRecord(
        id: json['id'] as String,
        memberName: (json['memberName'] as String?) ?? '',
        groupLabel: (json['groupLabel'] as String?) ?? '',
        amountToman: (json['amountToman'] as int?) ?? 0,
        paidDateKey: (json['paidDateKey'] as String?) ?? '',
        dueDateKey: (json['dueDateKey'] as String?) ?? '',
        isPaid: (json['isPaid'] as bool?) ?? true,
      );
}

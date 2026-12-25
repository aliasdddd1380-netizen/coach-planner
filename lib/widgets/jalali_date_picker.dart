import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../utils/jalali_helpers.dart';

class JalaliDatePickerRow extends StatelessWidget {
  final Jalali value;
  final ValueChanged<Jalali> onChanged;

  const JalaliDatePickerRow({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final years = [1404, 1405, 1406, 1407, 1408];
    if (!years.contains(value.year)) years.add(value.year);
    years.sort();

    final maxDays = Jalali(value.year, value.month, 1).monthLength;
    final dayVal = value.day > maxDays ? maxDays : value.day;

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: DropdownButtonFormField<int>(
            key: ValueKey('m-${value.year}-${value.month}'),
            initialValue: value.month,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'ماه'),
            items: List.generate(12, (i) {
              return DropdownMenuItem(
                value: i + 1,
                child: Text(JalaliHelpers.monthsFa[i], overflow: TextOverflow.ellipsis),
              );
            }),
            onChanged: (m) {
              if (m == null) return;
              final len = Jalali(value.year, m, 1).monthLength;
              onChanged(Jalali(value.year, m, dayVal > len ? len : dayVal));
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButtonFormField<int>(
            key: ValueKey('d-${value.year}-${value.month}-$dayVal'),
            initialValue: dayVal,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'روز'),
            items: List.generate(maxDays, (i) {
              return DropdownMenuItem(
                value: i + 1,
                child: Text(JalaliHelpers.toFa(i + 1)),
              );
            }),
            onChanged: (d) {
              if (d == null) return;
              onChanged(Jalali(value.year, value.month, d));
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 1,
          child: DropdownButtonFormField<int>(
            key: ValueKey('y-${value.year}'),
            initialValue: value.year,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'سال'),
            items: years.map((y) {
              return DropdownMenuItem(
                value: y,
                child: Text(JalaliHelpers.toFa(y)),
              );
            }).toList(),
            onChanged: (y) {
              if (y == null) return;
              final len = Jalali(y, value.month, 1).monthLength;
              onChanged(Jalali(y, value.month, dayVal > len ? len : dayVal));
            },
          ),
        ),
      ],
    );
  }
}

Future<Jalali?> showJalaliDatePickerSheet({
  required BuildContext context,
  required Jalali initial,
  String title = 'انتخاب تاریخ شمسی',
}) async {
  Jalali selected = initial;
  return showModalBottomSheet<Jalali>(
    context: context,
    backgroundColor: const Color(0xFF101423),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              JalaliDatePickerRow(
                value: selected,
                onChanged: (d) => setState(() => selected = d),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, selected),
                child: Text('تأیید (${JalaliHelpers.formatFull(selected)})'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

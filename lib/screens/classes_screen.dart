import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:uuid/uuid.dart';

import '../models/coach_class.dart';
import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';
import '../widgets/glass_card.dart';
import '../widgets/jalali_date_picker.dart';

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  String? _selectedClassId;
  SchedulePattern _pattern = SchedulePattern.even;
  final Set<int> _customDays = {0, 2, 4};
  Jalali _start = Jalali.now();
  Jalali _end = Jalali.now().addDays(30);
  bool _skipHolidays = true;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CoachProvider>();
    final accent = FlowlinePalette.accentForMood(provider.currentMood);

    if (_selectedClassId == null && provider.classes.isNotEmpty) {
      _selectedClassId = provider.classes.first.id;
    } else if (_selectedClassId != null && !provider.classes.any((c) => c.id == _selectedClassId)) {
      _selectedClassId = provider.classes.isNotEmpty ? provider.classes.first.id : null;
    }

    final matches = JalaliHelpers.matchingDatesInRange(
      start: _start,
      end: _end,
      pattern: _pattern,
      customWeekdays: _customDays,
      skipHolidays: _skipHolidays,
      customHolidays: provider.customHolidays,
    );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 108),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('کلاس‌ها و زمان‌بندی', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => _openClassEditor(context, provider, null),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('کلاس جدید', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Defined Classes Card
          GlassCard(
            glowColor: accent,
            child: provider.classes.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'هنوز کلاسی تعریف نشده است. روی «کلاس جدید» بزنید.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: FlowlinePalette.textSecondary),
                    ),
                  )
                : Column(
                    children: provider.classes.map((c) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: Colors.white.withValues(alpha: 0.04),
                          border: Border.all(color: FlowlinePalette.borderHairline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(c.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                                      Text(
                                        '${JalaliHelpers.toFa(c.startTime)} تا ${JalaliHelpers.toFa(c.endTime)} • ${JalaliHelpers.toFa(c.groups.length)} گروه',
                                        style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => _openClassEditor(context, provider, c),
                                  icon: const Icon(Icons.edit_rounded, size: 18, color: FlowlinePalette.cyanIce),
                                ),
                                IconButton(
                                  onPressed: () => provider.deleteClass(c.id),
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: FlowlinePalette.danger),
                                ),
                              ],
                            ),
                            if (c.groups.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: c.groups
                                    .map((g) => Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: accent.withValues(alpha: 0.14),
                                            borderRadius: BorderRadius.circular(999),
                                          ),
                                          child: Text(g.name, style: TextStyle(fontSize: 11, color: accent, fontWeight: FontWeight.w600)),
                                        ))
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 12),

          // Bulk Range Scheduler Card
          GlassCard(
            strong: true,
            glowColor: FlowlinePalette.cyanIce,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('زمان‌بندی بازه‌ای (زوج / فرد / ترکیبی)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey(_selectedClassId),
                  initialValue: _selectedClassId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'انتخاب کلاس'),
                  items: provider.classes
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedClassId = v),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<SchedulePattern>(
                    segments: const [
                      ButtonSegment(value: SchedulePattern.even, label: Text('روزهای زوج')),
                      ButtonSegment(value: SchedulePattern.odd, label: Text('روزهای فرد')),
                      ButtonSegment(value: SchedulePattern.custom, label: Text('ترکیبی')),
                    ],
                    selected: {_pattern},
                    onSelectionChanged: (s) => setState(() => _pattern = s.first),
                  ),
                ),
                const SizedBox(height: 8),
                if (_pattern == SchedulePattern.custom)
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: List.generate(7, (i) {
                      final active = _customDays.contains(i);
                      return FilterChip(
                        label: Text(JalaliHelpers.weekdaysFa[i], style: const TextStyle(fontSize: 11.5)),
                        selected: active,
                        onSelected: (v) => setState(() {
                          if (v) {
                            _customDays.add(i);
                          } else {
                            _customDays.remove(i);
                          }
                        }),
                      );
                    }),
                  )
                else
                  Wrap(
                    spacing: 6,
                    children: (_pattern == SchedulePattern.even ? [0, 2, 4] : [1, 3, 5])
                        .map((i) => Chip(label: Text(JalaliHelpers.weekdaysFa[i], style: const TextStyle(fontSize: 11.5))))
                        .toList(),
                  ),
                const SizedBox(height: 12),
                const Text('از تاریخ (شمسی):', style: TextStyle(fontSize: 12, color: FlowlinePalette.textSecondary)),
                const SizedBox(height: 6),
                JalaliDatePickerRow(value: _start, onChanged: (v) => setState(() => _start = v)),
                const SizedBox(height: 10),
                const Text('تا تاریخ (شمسی):', style: TextStyle(fontSize: 12, color: FlowlinePalette.textSecondary)),
                const SizedBox(height: 6),
                JalaliDatePickerRow(value: _end, onChanged: (v) => setState(() => _end = v)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('رد کردن جمعه‌ها و تعطیلات رسمی/دلخواه', style: TextStyle(fontSize: 12.5)),
                  value: _skipHolidays,
                  onChanged: (v) => setState(() => _skipHolidays = v),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: FlowlinePalette.cyanIce.withValues(alpha: 0.14),
                    border: Border.all(color: FlowlinePalette.cyanIce.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('تعداد روزهای منطبق:', style: TextStyle(fontSize: 12.5)),
                      Text(
                        '${JalaliHelpers.toFa(matches.length)} روز',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: FlowlinePalette.cyanIce),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _selectedClassId == null || matches.isEmpty
                        ? null
                        : () async {
                            final added = await provider.bulkScheduleClass(
                              classId: _selectedClassId!,
                              dates: matches,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('${JalaliHelpers.toFa(added)} جلسه جدید در تقویم ثبت شد.')),
                              );
                            }
                          },
                    child: const Text('اعمال برنامه روی این بازه', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openClassEditor(
    BuildContext context,
    CoachProvider provider,
    CoachClass? existing,
  ) async {
    const uuid = Uuid();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final startCtrl = TextEditingController(text: existing?.startTime ?? '08:00');
    final endCtrl = TextEditingController(text: existing?.endTime ?? '09:00');
    final noteCtrl = TextEditingController(text: existing?.reminderNote ?? '');
    int leadMin = existing?.leadMinutes ?? 30;
    final groups = existing != null
        ? existing.groups.map((g) => ClassGroup(id: g.id, name: g.name, note: g.note)).toList()
        : [
            ClassGroup(id: 'grp_${uuid.v4()}', name: 'گروه ۱: ۴۰ تا ۶۰ سال', note: 'سطح متوسط'),
            ClassGroup(id: 'grp_${uuid.v4()}', name: 'گروه ۲: ۲۰ تا ۴۵ سال', note: 'پرشدت / قدرتی'),
            ClassGroup(id: 'grp_${uuid.v4()}', name: 'گروه ۳: مبتدی', note: 'آموزش فرم'),
          ];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'تعریف کلاس جدید' : 'ویرایش کلاس', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'نام کلاس *')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: startCtrl, decoration: const InputDecoration(labelText: 'شروع (HH:mm)'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: endCtrl, decoration: const InputDecoration(labelText: 'پایان (HH:mm)'))),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: leadMin,
                  decoration: const InputDecoration(labelText: 'یادآور قبل از کلاس'),
                  items: const [0, 15, 30, 60, 120]
                      .map((m) => DropdownMenuItem(
                            value: m,
                            child: Text(m == 0 ? 'بدون یادآور' : '${JalaliHelpers.toFa(m)} دقیقه قبل'),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => leadMin = v ?? 30),
                ),
                const SizedBox(height: 10),
                TextField(controller: noteCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'نکته یادآوری قبل از کلاس')),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('زیرگروه‌های کلاس', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    TextButton(
                      onPressed: () => setState(() {
                        groups.add(ClassGroup(id: 'grp_${uuid.v4()}', name: 'گروه ${JalaliHelpers.toFa(groups.length + 1)}'));
                      }),
                      child: const Text('+ افزودن گروه'),
                    ),
                  ],
                ),
                ...groups.asMap().entries.map((entry) {
                  final i = entry.key;
                  final g = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            initialValue: g.name,
                            decoration: const InputDecoration(isDense: true, hintText: 'نام گروه'),
                            onChanged: (v) => g.name = v,
                          ),
                        ),
                        if (groups.length > 1)
                          IconButton(
                            onPressed: () => setState(() => groups.removeAt(i)),
                            icon: const Icon(Icons.remove_circle_outline, color: FlowlinePalette.danger, size: 18),
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: FlowlinePalette.indigo),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final cls = CoachClass(
                  id: existing?.id ?? 'cls_${uuid.v4()}',
                  name: nameCtrl.text.trim(),
                  startTime: startCtrl.text.trim().isEmpty ? '08:00' : startCtrl.text.trim(),
                  endTime: endCtrl.text.trim().isEmpty ? '09:00' : endCtrl.text.trim(),
                  leadMinutes: leadMin,
                  reminderNote: noteCtrl.text.trim(),
                  groups: groups,
                );
                await provider.saveClass(cls);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
  }
}

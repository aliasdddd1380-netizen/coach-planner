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
    final accent = provider.currentCustomGlowColor;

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
        padding: const EdgeInsets.fromLTRB(
          FlowlinePalette.screenPadH,
          12,
          FlowlinePalette.screenPadH,
          28,
        ),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'کلاس‌ها و زمان‌بندی',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: FlowlinePalette.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
                onPressed: () => _openClassEditor(context, provider, null),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('کلاس جدید'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Defined Classes List
          if (provider.classes.isEmpty)
            GlassCard(
              child: FlowlineEmptyState(
                icon: Icons.fitness_center_rounded,
                title: 'هنوز کلاسی تعریف نشده',
                subtitle: 'اولین کلاس خود را با زیرگروه‌ها و رنگ اختصاصی بسازید',
                actionLabel: 'ساخت کلاس جدید',
                accent: accent,
                onAction: () => _openClassEditor(context, provider, null),
              ),
            )
          else
            ...provider.classes.map((c) {
              final classColor = FlowlinePalette.colorForKey(c.glowColorKey);
              return Padding(
                padding: const EdgeInsets.only(bottom: FlowlinePalette.cardGap),
                child: GlassCard(
                  glowColor: classColor,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: classColor,
                              boxShadow: [
                                BoxShadow(color: classColor.withValues(alpha: 0.6), blurRadius: 8),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.name,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: FlowlinePalette.textPrimary),
                                ),
                                Text(
                                  '${JalaliHelpers.toFa(c.startTime)} تا ${JalaliHelpers.toFa(c.endTime)}  •  ${JalaliHelpers.toFa(c.groups.length)} گروه',
                                  style: const TextStyle(fontSize: 12, color: FlowlinePalette.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _openClassEditor(context, provider, c),
                            icon: const Icon(Icons.edit_outlined, size: 18, color: FlowlinePalette.textSecondary),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('حذف کلاس'),
                                  content: Text('آیا «${c.name}» و تمام جلسات برنامه‌ریزی‌شده آن حذف شوند؟'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: FlowlinePalette.danger, foregroundColor: Colors.white),
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('حذف'),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true) {
                                await provider.deleteClass(c.id);
                              }
                            },
                            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: FlowlinePalette.danger),
                          ),
                        ],
                      ),
                      if (c.groups.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: c.groups.map((g) {
                            final hasInjury = g.injuryNote.trim().isNotEmpty;
                            return FlowlinePill(
                              label: hasInjury ? '${g.name} ⚠' : g.name,
                              color: hasInjury ? FlowlinePalette.rose : classColor,
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),

          const SizedBox(height: 6),

          // Bulk Range Scheduler Card (FIXED Apply Range + Time Conflict Check)
          GlassCard(
            strong: true,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'زمان‌بندی بازه‌ای',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: FlowlinePalette.textPrimary),
                ),
                const SizedBox(height: 2),
                const Text(
                  'افزودن یکجای کلاس روی روزهای زوج، فرد یا ترکیبی',
                  style: TextStyle(fontSize: 12, color: FlowlinePalette.textMuted),
                ),
                const SizedBox(height: 14),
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
                      ButtonSegment(value: SchedulePattern.even, label: Text('زوج')),
                      ButtonSegment(value: SchedulePattern.odd, label: Text('فرد')),
                      ButtonSegment(value: SchedulePattern.custom, label: Text('ترکیبی')),
                    ],
                    selected: {_pattern},
                    onSelectionChanged: (s) => setState(() => _pattern = s.first),
                  ),
                ),
                const SizedBox(height: 10),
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
                        .map((i) => FlowlinePill(label: JalaliHelpers.weekdaysFa[i], color: accent))
                        .toList(),
                  ),
                const SizedBox(height: 14),
                const Text('از تاریخ', style: TextStyle(fontSize: 11.5, color: FlowlinePalette.textSecondary)),
                const SizedBox(height: 6),
                JalaliDatePickerRow(value: _start, onChanged: (v) => setState(() => _start = v)),
                const SizedBox(height: 10),
                const Text('تا تاریخ', style: TextStyle(fontSize: 11.5, color: FlowlinePalette.textSecondary)),
                const SizedBox(height: 6),
                JalaliDatePickerRow(value: _end, onChanged: (v) => setState(() => _end = v)),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('رد کردن جمعه‌ها و تعطیلات', style: TextStyle(fontSize: 12.5)),
                  value: _skipHolidays,
                  onChanged: (v) => setState(() => _skipHolidays = v),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    color: FlowlinePalette.cyanIce.withValues(alpha: 0.10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('روزهای منطبق:', style: TextStyle(fontSize: 12.5, color: FlowlinePalette.textBody)),
                      Text(
                        '${JalaliHelpers.toFa(matches.length)} روز',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: FlowlinePalette.cyanIce),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
                    onPressed: _selectedClassId == null || matches.isEmpty
                        ? null
                        : () => _applyBulkRangeWithConflictCheck(context, provider, _selectedClassId!, matches),
                    child: const Text('اعمال بازه روی تقویم'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: FlowlinePalette.cardGap),

          // Week Templates Card
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('قالب‌های هفتگی', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                    TextButton.icon(
                      onPressed: () => _saveWeekTemplateDialog(context, provider),
                      icon: const Icon(Icons.bookmark_add_outlined, size: 17),
                      label: const Text('ذخیره هفته', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                if (provider.weekTemplates.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      'برنامه هفته فعلی تقویم را می‌توانید ذخیره و روی هفته‌های دیگر تکرار کنید.',
                      style: TextStyle(fontSize: 12, color: FlowlinePalette.textMuted, height: 1.5),
                    ),
                  )
                else
                  ...provider.weekTemplates.map((tpl) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(tpl.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                        subtitle: Text('${JalaliHelpers.toFa(tpl.totalEntries)} جلسه', style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted)),
                        trailing: Wrap(
                          spacing: 4,
                          children: [
                            OutlinedButton(
                              onPressed: () async {
                                final n = await provider.applyWeekTemplate(tpl, provider.selectedDate, weeksCount: 1);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('قالب روی ${JalaliHelpers.toFa(n)} جلسه اعمال شد.')),
                                  );
                                }
                              },
                              child: const Text('اعمال', style: TextStyle(fontSize: 11.5)),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.delete_outline_rounded, size: 18, color: FlowlinePalette.danger),
                              onPressed: () => provider.deleteWeekTemplate(tpl.id),
                            ),
                          ],
                        ),
                      )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _applyBulkRangeWithConflictCheck(
    BuildContext context,
    CoachProvider provider,
    String classId,
    List<Jalali> matches,
  ) async {
    final cls = provider.findClass(classId);
    if (cls == null) return;
    final conflicts = provider.findTimeConflicts(targetClass: cls, dates: matches);

    if (conflicts.isNotEmpty) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('هشدار تداخل زمانی', style: TextStyle(color: FlowlinePalette.amberGold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${JalaliHelpers.toFa(conflicts.length)} تداخل زمانی پیدا شد:'),
                const SizedBox(height: 8),
                ...conflicts.take(5).map((c) => Text('• $c', style: const TextStyle(fontSize: 12))),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: FlowlinePalette.amberGold, foregroundColor: Colors.black),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ادامه'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }

    final added = await provider.bulkScheduleClass(
      classId: classId,
      dates: matches,
      pattern: _pattern,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${JalaliHelpers.toFa(added)} جلسه جدید در تقویم ثبت شد.'),
        ),
      );
    }
  }

  Future<void> _saveWeekTemplateDialog(BuildContext context, CoachProvider provider) async {
    final ctrl = TextEditingController(text: 'قالب ${JalaliHelpers.monthsFa[provider.selectedDate.month - 1]}');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ذخیره قالب هفتگی'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'نام قالب')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          ElevatedButton(
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              await provider.saveCurrentWeekAsTemplate(name);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('ذخیره'),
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
    final warmupCtrl = TextEditingController(text: existing?.warmupNote ?? '');
    final cooldownCtrl = TextEditingController(text: existing?.cooldownNote ?? '');
    int leadMin = existing?.leadMinutes ?? 30;
    String glowKey = existing?.glowColorKey ?? 'indigo';
    final groups = existing != null
        ? existing.groups.map((g) => g.copyWith()).toList()
        : [
            ClassGroup(id: 'grp_${uuid.v4()}', name: 'گروه ۱: ۴۰ تا ۶۰ سال', note: 'سطح متوسط'),
            ClassGroup(id: 'grp_${uuid.v4()}', name: 'گروه ۲: ۲۰ تا ۴۵ سال', note: 'پرشدت / قدرتی'),
            ClassGroup(id: 'grp_${uuid.v4()}', name: 'گروه ۳: مبتدی', note: 'آموزش فرم'),
          ];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'تعریف کلاس جدید' : 'ویرایش کلاس'),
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
                const SizedBox(height: 12),
                // #22 Custom Ambient Glow Color Picker
                const Text('رنگ تم اختصاصی کلاس', style: TextStyle(fontSize: 12, color: FlowlinePalette.textSecondary)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: FlowlinePalette.glowOptions.entries.map((e) {
                    final selected = glowKey == e.key;
                    return GestureDetector(
                      onTap: () => setState(() => glowKey = e.key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: e.value.color,
                          border: Border.all(
                            color: selected ? Colors.white : Colors.transparent,
                            width: 2.2,
                          ),
                          boxShadow: selected
                              ? [BoxShadow(color: e.value.color.withValues(alpha: 0.7), blurRadius: 10)]
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                TextField(controller: noteCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'نکته یادآوری قبل از کلاس')),
                const SizedBox(height: 10),
                TextField(controller: warmupCtrl, decoration: const InputDecoration(labelText: 'گرم‌کردن ثابت کلاس (اختیاری)')),
                const SizedBox(height: 8),
                TextField(controller: cooldownCtrl, decoration: const InputDecoration(labelText: 'سردکردن ثابت کلاس (اختیاری)')),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('زیرگروه‌ها و محدودیت‌ها', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    TextButton(
                      onPressed: () => setState(() {
                        groups.add(ClassGroup(id: 'grp_${uuid.v4()}', name: 'گروه ${JalaliHelpers.toFa(groups.length + 1)}'));
                      }),
                      child: const Text('+ افزودن'),
                    ),
                  ],
                ),
                ...groups.asMap().entries.map((entry) {
                  final i = entry.key;
                  final g = entry.value;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.03),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: FlowlinePalette.borderSoft, width: 0.8),
                    ),
                    child: Column(
                      children: [
                        Row(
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
                                visualDensity: VisualDensity.compact,
                                onPressed: () => setState(() => groups.removeAt(i)),
                                icon: const Icon(Icons.remove_circle_outline, color: FlowlinePalette.danger, size: 18),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // #30 Injury / Mobility Limitation Banner Editor
                        TextFormField(
                          initialValue: g.injuryNote,
                          decoration: const InputDecoration(
                            isDense: true,
                            hintText: 'محدودیت حرکتی / آسیب‌دیدگی (اختیاری)',
                            prefixIcon: Icon(Icons.healing_outlined, size: 15, color: FlowlinePalette.rose),
                          ),
                          onChanged: (v) => g.injuryNote = v,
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
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final cls = CoachClass(
                  id: existing?.id ?? 'cls_${uuid.v4()}',
                  name: nameCtrl.text.trim(),
                  startTime: startCtrl.text.trim().isEmpty ? '08:00' : startCtrl.text.trim(),
                  endTime: endCtrl.text.trim().isEmpty ? '09:00' : endCtrl.text.trim(),
                  leadMinutes: leadMin,
                  reminderNote: noteCtrl.text.trim(),
                  glowColorKey: glowKey,
                  warmupNote: warmupCtrl.text.trim(),
                  cooldownNote: cooldownCtrl.text.trim(),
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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';
import 'jalali_date_picker.dart';

enum BroadcastMode { allMarked, byWeeks, manualDates }

/// کپی و انتشار انتخابی پوستر روی بازه: کل روزهای نشان‌دار، هفته‌های انتخابی (۱ تا ۴)، یا تاریخ‌های دلخواه (#2)
Future<void> showBroadcastPosterSheet(
  BuildContext context, {
  required String classId,
  required String groupId,
  required List<String> posterIds,
}) async {
  final provider = context.read<CoachProvider>();
  BroadcastMode mode = BroadcastMode.byWeeks;
  SchedulePattern pattern = SchedulePattern.even;
  final customDays = <int>{0, 2, 4};
  Jalali start = provider.selectedDate;
  Jalali end = start.addDays(27);
  bool skipHolidays = true;

  final selectedWeeks = <int>{1, 3}; // Default example: repeat week 1 on week 3!
  final manualKeys = <String>{};

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF121728),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          final allMatches = JalaliHelpers.matchingDatesInRange(
            start: start,
            end: end,
            pattern: pattern,
            customWeekdays: customDays,
            skipHolidays: skipHolidays,
            customHolidays: provider.customHolidays,
          );

          final targetKeys = <String>[];
          for (final d in allMatches) {
            final key = JalaliHelpers.toKey(d);
            final dayDiff = d.julianDayNumber - start.julianDayNumber;
            final weekIndex = (dayDiff ~/ 7) + 1;
            if (mode == BroadcastMode.allMarked) {
              targetKeys.add(key);
            } else if (mode == BroadcastMode.byWeeks) {
              if (selectedWeeks.contains(weekIndex)) targetKeys.add(key);
            } else {
              if (manualKeys.contains(key)) targetKeys.add(key);
            }
          }

          return DraggableScrollableSheet(
            initialChildSize: 0.82,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (ctx, scrollCtrl) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('کپی انتخابی پوستر روی بازه', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
                      ],
                    ),
                    Expanded(
                      child: ListView(
                        controller: scrollCtrl,
                        children: [
                          Text(
                            'تعداد ${JalaliHelpers.toFa(posterIds.length)} پوستر از این گروه برای انتشار انتخاب شده‌اند.',
                            style: const TextStyle(fontSize: 12, color: FlowlinePalette.textSecondary),
                          ),
                          const SizedBox(height: 12),
                          SegmentedButton<BroadcastMode>(
                            segments: const [
                              ButtonSegment(value: BroadcastMode.allMarked, label: Text('کل بازه', style: TextStyle(fontSize: 11))),
                              ButtonSegment(value: BroadcastMode.byWeeks, label: Text('انتخاب هفته', style: TextStyle(fontSize: 11))),
                              ButtonSegment(value: BroadcastMode.manualDates, label: Text('انتخاب دستی', style: TextStyle(fontSize: 11))),
                            ],
                            selected: {mode},
                            onSelectionChanged: (s) => setState(() => mode = s.first),
                          ),
                          const SizedBox(height: 12),
                          SegmentedButton<SchedulePattern>(
                            segments: const [
                              ButtonSegment(value: SchedulePattern.even, label: Text('زوج', style: TextStyle(fontSize: 11))),
                              ButtonSegment(value: SchedulePattern.odd, label: Text('فرد', style: TextStyle(fontSize: 11))),
                              ButtonSegment(value: SchedulePattern.custom, label: Text('ترکیبی', style: TextStyle(fontSize: 11))),
                            ],
                            selected: {pattern},
                            onSelectionChanged: (s) => setState(() => pattern = s.first),
                          ),
                          if (pattern == SchedulePattern.custom) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              children: List.generate(7, (i) {
                                return FilterChip(
                                  label: Text(JalaliHelpers.weekdaysFa[i], style: const TextStyle(fontSize: 11)),
                                  selected: customDays.contains(i),
                                  onSelected: (v) => setState(() {
                                    if (v) {
                                      customDays.add(i);
                                    } else {
                                      customDays.remove(i);
                                    }
                                  }),
                                );
                              }),
                            ),
                          ],
                          const SizedBox(height: 12),
                          const Text('از تاریخ:', style: TextStyle(fontSize: 12, color: FlowlinePalette.textSecondary)),
                          const SizedBox(height: 6),
                          JalaliDatePickerRow(value: start, onChanged: (v) => setState(() => start = v)),
                          const SizedBox(height: 10),
                          const Text('تا تاریخ:', style: TextStyle(fontSize: 12, color: FlowlinePalette.textSecondary)),
                          const SizedBox(height: 6),
                          JalaliDatePickerRow(value: end, onChanged: (v) => setState(() => end = v)),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('رد کردن تعطیلات و جمعه‌ها', style: TextStyle(fontSize: 12.5)),
                            value: skipHolidays,
                            onChanged: (v) => setState(() => skipHolidays = v),
                          ),
                          if (mode == BroadcastMode.byWeeks) ...[
                            const SizedBox(height: 6),
                            const Text('هفته‌هایی که این پوستر اعمال شود:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [1, 2, 3, 4, 5].map((w) {
                                return FilterChip(
                                  label: Text('هفته ${JalaliHelpers.toFa(w)}'),
                                  selected: selectedWeeks.contains(w),
                                  selectedColor: FlowlinePalette.indigo.withValues(alpha: 0.35),
                                  onSelected: (v) => setState(() {
                                    if (v) {
                                      selectedWeeks.add(w);
                                    } else {
                                      selectedWeeks.remove(w);
                                    }
                                  }),
                                );
                              }).toList(),
                            ),
                          ],
                          if (mode == BroadcastMode.manualDates) ...[
                            const SizedBox(height: 6),
                            const Text('تاریخ‌های مورد نظر را تیک بزنید:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            ...allMatches.map((d) {
                              final key = JalaliHelpers.toKey(d);
                              return CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                value: manualKeys.contains(key),
                                title: Text(JalaliHelpers.formatFull(d), style: const TextStyle(fontSize: 12.5)),
                                onChanged: (v) => setState(() {
                                  if (v == true) {
                                    manualKeys.add(key);
                                  } else {
                                    manualKeys.remove(key);
                                  }
                                }),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: FlowlinePalette.indigo,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: targetKeys.isEmpty
                          ? null
                          : () async {
                              final rt = switch (pattern) {
                                SchedulePattern.even => 'even',
                                SchedulePattern.odd => 'odd',
                                SchedulePattern.custom => 'custom',
                              };
                              await provider.broadcastPostersToDates(
                                classId: classId,
                                groupId: groupId,
                                posterIds: posterIds,
                                dateKeys: targetKeys,
                                rangeType: rt,
                              );
                              if (ctx.mounted) {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('پوسترها روی ${JalaliHelpers.toFa(targetKeys.length)} روز انتخاب‌شده کپی شدند.')),
                                );
                              }
                            },
                      child: Text('اعمال روی ${JalaliHelpers.toFa(targetKeys.length)} روز انتخاب‌شده'),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
    },
  );
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../models/class_session.dart';
import '../models/coach_class.dart';
import '../models/workout_poster.dart';
import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';
import '../widgets/attach_poster_sheet.dart';
import '../widgets/flowline_calendar_grid.dart';
import '../widgets/glass_card.dart';
import '../widgets/jalali_date_picker.dart';
import '../widgets/poster_lightbox.dart';
import '../widgets/segmented_progress_bar.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CoachProvider>();
    final mood = provider.currentMood;
    final accent = FlowlinePalette.accentForMood(mood);
    final selected = provider.selectedDate;
    final selectedKey = provider.selectedDateKey;
    final daySessions = provider.sessionsForKey(selectedKey);
    final offHoliday = JalaliHelpers.getOfficialHoliday(selected);
    final customHoliday = provider.customHolidays[selectedKey];
    final mStats = provider.monthlyStats(provider.visibleMonth.year, provider.visibleMonth.month);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 108),
        children: [
          // Brand Header
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: LinearGradient(
                    colors: [accent, FlowlinePalette.secondaryGlowForMood(mood)],
                  ),
                  boxShadow: [
                    BoxShadow(color: accent.withValues(alpha: 0.4), blurRadius: 14),
                  ],
                ),
                child: const Icon(Icons.fitness_center_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('مربی علی اسدی', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(
                      JalaliHelpers.formatFull(Jalali.now()),
                      style: TextStyle(fontSize: 11.5, color: accent, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              _MoodBadge(mood: mood),
            ],
          ),
          const SizedBox(height: 14),

          // Flowline Animated Glass Calendar Grid
          FlowlineCalendarGrid(provider: provider),
          const SizedBox(height: 12),

          // Segmented Monthly Progress Panel (Flowline Stats)
          GlassCard(
            glowColor: accent,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: SegmentedProgressBar(
              title: 'پیشرفت جلسات ${JalaliHelpers.monthsFa[provider.visibleMonth.month - 1]}',
              completed: mStats.completed,
              total: mStats.total,
              accent: accent,
            ),
          ),
          const SizedBox(height: 12),

          // Floating Frosted Day Preview Card with AnimatedSwitcher
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(anim),
                child: child,
              ),
            ),
            child: GlassCard(
              key: ValueKey(selectedKey),
              strong: true,
              glowColor: accent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              JalaliHelpers.formatFull(selected),
                              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                            ),
                            Text(
                              JalaliHelpers.formatGregorianSub(selected),
                              style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: customHoliday != null ? FlowlinePalette.amberGold : FlowlinePalette.textSecondary,
                          backgroundColor: customHoliday != null
                              ? FlowlinePalette.amberGold.withValues(alpha: 0.14)
                              : Colors.white.withValues(alpha: 0.06),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                        ),
                        onPressed: () => _toggleHolidayDialog(context, provider, selectedKey, customHoliday),
                        icon: Icon(customHoliday != null ? Icons.event_available_rounded : Icons.event_busy_rounded, size: 15),
                        label: Text(
                          customHoliday != null ? 'حذف تعطیلی' : 'تعطیل دلخواه',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  if (offHoliday != null || customHoliday != null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (offHoliday != null)
                          _TagChip(label: 'تعطیل رسمی: $offHoliday', color: FlowlinePalette.danger),
                        if (customHoliday != null)
                          _TagChip(label: 'تعطیل دلخواه: $customHoliday', color: FlowlinePalette.amberGold),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () => _showAddClassToDayDialog(context, provider, selectedKey),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('افزودن کلاس به این روز', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (daySessions.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: FlowlinePalette.borderHairline),
                        color: Colors.white.withValues(alpha: 0.025),
                      ),
                      child: const Text(
                        'برای این روز هنوز کلاسی برنامه‌ریزی نشده است.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: FlowlinePalette.textSecondary),
                      ),
                    )
                  else
                    ...daySessions.map((occ) {
                      final cls = provider.findClass(occ.classId);
                      if (cls == null) return const SizedBox.shrink();
                      return _SessionCard(
                        session: occ,
                        coachClass: cls,
                        accent: accent,
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleHolidayDialog(
    BuildContext context,
    CoachProvider provider,
    String dateKey,
    String? existing,
  ) async {
    if (existing != null) {
      await provider.toggleCustomHoliday(dateKey, null);
      return;
    }
    final ctrl = TextEditingController(text: 'تعطیلی باشگاه');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ثبت تعطیل دلخواه', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'توضیح یا علت'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: FlowlinePalette.amberGold, foregroundColor: Colors.black),
            onPressed: () async {
              await provider.toggleCustomHoliday(dateKey, ctrl.text.trim().isEmpty ? 'تعطیل دلخواه' : ctrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('ثبت تعطیلی'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddClassToDayDialog(
    BuildContext context,
    CoachProvider provider,
    String dateKey,
  ) async {
    if (provider.classes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ابتدا از تب «کلاس‌ها» یک کلاس تعریف کنید.')),
      );
      return;
    }
    String selectedId = provider.classes.first.id;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('افزودن کلاس به این روز', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          content: DropdownButtonFormField<String>(
            initialValue: selectedId,
            isExpanded: true,
            items: provider.classes
                .map((c) => DropdownMenuItem(
                      value: c.id,
                      child: Text('${c.name} (${JalaliHelpers.toFa(c.startTime)})', overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => selectedId = v);
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: FlowlinePalette.indigo),
              onPressed: () async {
                await provider.addSessionToDate(dateKey, selectedId);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('افزودن'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoodBadge extends StatelessWidget {
  final DayMood mood;
  const _MoodBadge({required this.mood});

  @override
  Widget build(BuildContext context) {
    final color = FlowlinePalette.accentForMood(mood);
    final label = switch (mood) {
      DayMood.coaching => 'روز تمرینی',
      DayMood.rest => 'استراحت / تعطیل',
      DayMood.peak => 'روز پرکلاس',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  final Color color;
  const _TagChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w700)),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final ClassSession session;
  final CoachClass coachClass;
  final Color accent;

  const _SessionCard({
    required this.session,
    required this.coachClass,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.read<CoachProvider>();
    final groups = coachClass.groups.isNotEmpty
        ? coachClass.groups
        : [ClassGroup(id: 'default', name: 'گروه اصلی')];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: session.completed
            ? FlowlinePalette.success.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.04),
        border: Border.all(
          color: session.completed
              ? FlowlinePalette.success.withValues(alpha: 0.4)
              : FlowlinePalette.borderHairline,
        ),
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
                    Text(coachClass.name, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      '${JalaliHelpers.toFa(coachClass.startTime)} تا ${JalaliHelpers.toFa(coachClass.endTime)}'
                      '${coachClass.leadMinutes > 0 ? '  •  یادآور ${JalaliHelpers.toFa(coachClass.leadMinutes)} دقیقه قبل' : ''}',
                      style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textSecondary),
                    ),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => provider.toggleSessionCompleted(session.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: session.completed
                        ? FlowlinePalette.success.withValues(alpha: 0.2)
                        : Colors.white.withValues(alpha: 0.08),
                    border: Border.all(
                      color: session.completed ? FlowlinePalette.success : FlowlinePalette.borderHairline,
                    ),
                  ),
                  child: Text(
                    session.completed ? '✓ انجام شد' : 'علامت انجام',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: session.completed ? FlowlinePalette.success : FlowlinePalette.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (coachClass.reminderNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: FlowlinePalette.cyanIce.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: FlowlinePalette.cyanIce.withValues(alpha: 0.24)),
              ),
              child: Text(
                '💡 ${coachClass.reminderNote}',
                style: const TextStyle(fontSize: 11.5, color: Color(0xFFBAE6FD)),
              ),
            ),
          ],
          const SizedBox(height: 10),
          // Independent Sub-groups
          ...groups.map((g) {
            final ids = session.groupPosters[g.id] ?? const <String>[];
            final posters = ids.map(provider.findPoster).whereType<WorkoutPoster>().toList();
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: const Color(0x66060911),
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
                            Text(g.name, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: accent)),
                            if (g.note.isNotEmpty)
                              Text(g.note, style: const TextStyle(fontSize: 11, color: FlowlinePalette.textSecondary)),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => showAttachPosterSheet(context, sessionId: session.id, groupId: g.id),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          minimumSize: Size.zero,
                          foregroundColor: FlowlinePalette.cyanIce,
                        ),
                        child: const Text('+ پوستر', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ),
                      if (posters.isNotEmpty)
                        TextButton(
                          onPressed: () => _openBulkPostersDialog(context, provider, coachClass.id, g.id, ids),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            foregroundColor: FlowlinePalette.textSecondary,
                          ),
                          child: const Text('بازه‌ای', style: TextStyle(fontSize: 11)),
                        ),
                    ],
                  ),
                  if (posters.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 86,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: posters.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (ctx, i) {
                          final p = posters[i];
                          final file = File(p.filePath);
                          return Stack(
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => PosterLightbox(
                                      posters: posters,
                                      initialIndex: i,
                                      disciplineName: provider.disciplineName,
                                    ),
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: SizedBox(
                                    width: 68,
                                    height: 86,
                                    child: file.existsSync()
                                        ? Image.file(file, fit: BoxFit.cover)
                                        : Container(
                                            color: const Color(0xFF1A2238),
                                            child: const Icon(Icons.broken_image_rounded, color: FlowlinePalette.textMuted),
                                          ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 3,
                                left: 3,
                                child: GestureDetector(
                                  onTap: () => provider.removePosterFromGroup(
                                    sessionId: session.id,
                                    groupId: g.id,
                                    posterId: p.id,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                      color: Colors.black87,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close, size: 12, color: FlowlinePalette.danger),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    alignment: Alignment.centerRight,
                    foregroundColor: FlowlinePalette.textSecondary,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  onPressed: () => _editPostNote(context, provider, session),
                  icon: const Icon(Icons.edit_note_rounded, size: 17),
                  label: Text(
                    session.postNote.isEmpty ? 'ثبت یادداشت بعد از کلاس...' : session.postNote,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => provider.deleteSession(session.id),
                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: FlowlinePalette.danger),
                tooltip: 'حذف جلسه',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editPostNote(BuildContext context, CoachProvider provider, ClassSession s) async {
    final ctrl = TextEditingController(text: s.postNote);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('یادداشت بعد از کلاس', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'نکات و بازخورد این جلسه...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: FlowlinePalette.indigo),
            onPressed: () async {
              await provider.updateSessionPostNote(s.id, ctrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
  }

  Future<void> _openBulkPostersDialog(
    BuildContext context,
    CoachProvider provider,
    String classId,
    String groupId,
    List<String> posterIds,
  ) async {
    SchedulePattern pattern = SchedulePattern.even;
    final customDays = <int>{0, 2, 4};
    Jalali start = provider.selectedDate;
    Jalali end = start.addDays(21);
    bool skipHolidays = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final matches = JalaliHelpers.matchingDatesInRange(
            start: start,
            end: end,
            pattern: pattern,
            customWeekdays: customDays,
            skipHolidays: skipHolidays,
            customHolidays: provider.customHolidays,
          );
          return AlertDialog(
            title: const Text('اعمال بازه‌ای پوسترها', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                        final sel = customDays.contains(i);
                        return FilterChip(
                          label: Text(JalaliHelpers.weekdaysFa[i], style: const TextStyle(fontSize: 11)),
                          selected: sel,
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
                    title: const Text('رد کردن تعطیلات و جمعه‌ها', style: TextStyle(fontSize: 12)),
                    value: skipHolidays,
                    onChanged: (v) => setState(() => skipHolidays = v),
                  ),
                  Text(
                    'تعداد روزهای منطبق: ${JalaliHelpers.toFa(matches.length)} روز',
                    style: const TextStyle(color: FlowlinePalette.cyanIce, fontWeight: FontWeight.w700, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: FlowlinePalette.indigo),
                onPressed: matches.isEmpty
                    ? null
                    : () async {
                        await provider.bulkApplyPosters(
                          classId: classId,
                          groupId: groupId,
                          posterIds: posterIds,
                          dates: matches,
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('پوسترها روی ${JalaliHelpers.toFa(matches.length)} روز اعمال شدند.')),
                          );
                        }
                      },
                child: const Text('اعمال'),
              ),
            ],
          );
        },
      ),
    );
  }
}

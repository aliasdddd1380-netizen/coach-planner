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
import '../widgets/broadcast_poster_sheet.dart';
import '../widgets/flowline_calendar_grid.dart';
import '../widgets/glass_card.dart';
import '../widgets/global_search_sheet.dart';
import '../widgets/jalali_date_picker.dart';
import '../widgets/poster_lightbox.dart';
import '../widgets/segmented_progress_bar.dart';
import '../widgets/split_screen_viewer.dart';
import '../widgets/weekly_summary_share_sheet.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CoachProvider>();
    final accent = provider.currentCustomGlowColor;
    final selected = provider.selectedDate;
    final selectedKey = provider.selectedDateKey;
    final todayKey = JalaliHelpers.toKey(Jalali.now());
    final daySessions = provider.sessionsForKey(selectedKey, applyShiftFilter: true);
    final offHoliday = JalaliHelpers.getOfficialHoliday(selected);
    final customHoliday = provider.customHolidays[selectedKey];
    final hasFatigue = provider.hasConsecutiveFatigue(selectedKey);
    final mStats = provider.monthlyStats(provider.visibleMonth.year, provider.visibleMonth.month);
    final styleStats = provider.monthlyStyleBreakdown(provider.visibleMonth.year, provider.visibleMonth.month);
    final upcoming = provider.nextUpcomingSession();
    final todayCount = provider.sessionsForKey(todayKey).length;
    final todayDone = provider.sessionsForKey(todayKey).where((s) => s.completed).length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          FlowlinePalette.screenPadH,
          provider.oneHandMode ? 52 : 12,
          FlowlinePalette.screenPadH,
          28,
        ),
        children: [
          // Clean, restrained header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'برنامه تمرین',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: FlowlinePalette.textPrimary,
                        height: 1.3,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      JalaliHelpers.formatFull(Jalali.now()),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: FlowlinePalette.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (selectedKey != todayKey)
                TextButton(
                  onPressed: provider.goToday,
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    minimumSize: Size.zero,
                    backgroundColor: accent.withValues(alpha: 0.12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  child: const Text('امروز', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                ),
              IconButton(
                tooltip: 'جستجوی سراسری',
                onPressed: () => GlobalSearchSheet.show(context, provider),
                icon: const Icon(Icons.search_rounded, color: FlowlinePalette.textSecondary, size: 22),
              ),
              IconButton(
                tooltip: 'تصویر خلاصه هفته',
                onPressed: () => WeeklySummaryShareSheet.show(context, provider),
                icon: Icon(Icons.ios_share_rounded, color: accent, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // #42 Auto Deload Week Reminder (subtle, non-intrusive)
          if (provider.isDeloadWeekSuggested) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: FlowlinePalette.cyanIce.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: FlowlinePalette.cyanIce.withValues(alpha: 0.25), width: 0.8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.self_improvement_rounded, size: 17, color: FlowlinePalette.cyanIce),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'پیشنهاد هفته ریکاوری (Deload): بیش از ${JalaliHelpers.toFa(provider.deloadEveryWeeks)} هفته تمرین منظم انجام شده است.',
                      style: const TextStyle(fontSize: 12, color: FlowlinePalette.textBody),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // #58 Morning / Evening Shift Filter Pills
          Row(
            children: [
              for (final opt in const [
                ('all', 'همه شیفت‌ها'),
                ('morning', 'صبح'),
                ('evening', 'عصر'),
              ])
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: GestureDetector(
                    onTap: () => provider.setShiftFilter(opt.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5.5),
                      decoration: BoxDecoration(
                        color: provider.shiftFilter == opt.$1
                            ? accent.withValues(alpha: 0.18)
                            : Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: provider.shiftFilter == opt.$1
                              ? accent.withValues(alpha: 0.45)
                              : FlowlinePalette.borderSoft,
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        opt.$2,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: provider.shiftFilter == opt.$1 ? FontWeight.w600 : FontWeight.w500,
                          color: provider.shiftFilter == opt.$1
                              ? FlowlinePalette.textPrimary
                              : FlowlinePalette.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // #25 Compact Quick Today Overview / Mini Widget Preview
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            borderRadius: 18,
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: accent.withValues(alpha: 0.14),
                  ),
                  child: Icon(Icons.today_rounded, size: 19, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        todayCount == 0
                            ? 'امروز کلاسی ثبت نشده'
                            : 'امروز: ${JalaliHelpers.toFa(todayDone)} از ${JalaliHelpers.toFa(todayCount)} کلاس انجام شده',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: FlowlinePalette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        upcoming != null
                            ? 'بعدی: ${upcoming.coachClass.name} • ${JalaliHelpers.toFa(upcoming.coachClass.startTime)}'
                            : 'نمای سریع امروز (ذخیره برای ویجت)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.widgets_outlined, size: 16, color: FlowlinePalette.textMuted),
              ],
            ),
          ),
          const SizedBox(height: FlowlinePalette.cardGap),

          // Flowline Calendar Grid (#23 Week Strip, #24 Swipe, #27 Fatigue dot)
          FlowlineCalendarGrid(provider: provider),
          const SizedBox(height: FlowlinePalette.cardGap),

          // Monthly Progress & Restrained Balance Summary
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SegmentedProgressBar(
                  title: 'پیشرفت ${JalaliHelpers.monthsFa[provider.visibleMonth.month - 1]}',
                  completed: mStats.completed,
                  total: mStats.total,
                  accent: accent,
                ),
                if (styleStats.values.any((v) => v > 0)) ...[
                  const SizedBox(height: 12),
                  _TrainingBalanceStrip(stats: styleStats),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Selected Day Section Header
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            child: Column(
              key: ValueKey(selectedKey),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            JalaliHelpers.formatFull(selected),
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: FlowlinePalette.textPrimary,
                            ),
                          ),
                          Text(
                            JalaliHelpers.formatGregorianSub(selected),
                            style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: customHoliday != null ? FlowlinePalette.amberGold : FlowlinePalette.textSecondary,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        minimumSize: Size.zero,
                      ),
                      onPressed: () => _toggleHolidayDialog(context, provider, selectedKey, customHoliday),
                      child: Text(
                        customHoliday != null ? 'حذف تعطیلی' : 'تعطیل دلخواه',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton.filled(
                      tooltip: 'افزودن کلاس به این روز',
                      style: IconButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _showAddClassToDayDialog(context, provider, selectedKey),
                      icon: const Icon(Icons.add_rounded, size: 20),
                    ),
                  ],
                ),

                if (offHoliday != null || customHoliday != null) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (offHoliday != null) FlowlinePill(label: 'تعطیل رسمی: $offHoliday', color: FlowlinePalette.danger),
                      if (customHoliday != null) FlowlinePill(label: customHoliday, color: FlowlinePalette.amberGold),
                    ],
                  ),
                ],

                // #27 Fatigue / Repetition Balance Warning
                if (hasFatigue) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: FlowlinePalette.amberGold.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: FlowlinePalette.amberGold.withValues(alpha: 0.25), width: 0.8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, size: 17, color: FlowlinePalette.amberGold),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'هشدار فشار تکراری: ۳ روز متوالی با سبک مشابه یا شدت بالا ثبت شده است.',
                            style: TextStyle(fontSize: 12, color: Color(0xFFFFE5B4), height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 14),

                if (daySessions.isEmpty)
                  GlassCard(
                    child: FlowlineEmptyState(
                      icon: Icons.event_available_outlined,
                      title: 'این روز آزاد است',
                      subtitle: 'هنوز کلاسی برای این تاریخ برنامه‌ریزی نشده است',
                      actionLabel: 'افزودن کلاس',
                      accent: accent,
                      onAction: () => _showAddClassToDayDialog(context, provider, selectedKey),
                    ),
                  )
                else
                  ...daySessions.map((occ) {
                    final cls = provider.findClass(occ.classId);
                    if (cls == null) return const SizedBox.shrink();
                    return Padding(
                      key: ValueKey(occ.id),
                      padding: const EdgeInsets.only(bottom: FlowlinePalette.cardGap),
                      child: _SessionCard(session: occ, coachClass: cls, accent: FlowlinePalette.colorForKey(cls.glowColorKey)),
                    );
                  }),
              ],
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
        title: const Text('ثبت تعطیل دلخواه'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'علت تعطیلی')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: FlowlinePalette.amberGold, foregroundColor: Colors.black),
            onPressed: () async {
              await provider.toggleCustomHoliday(
                dateKey,
                ctrl.text.trim().isEmpty ? 'تعطیل دلخواه' : ctrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('ثبت'),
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
        const SnackBar(content: Text('ابتدا از تب «کلاس‌ها» یک کلاس جدید تعریف کنید.')),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: provider.amoledMode ? FlowlinePalette.amoledBlack : FlowlinePalette.sheetSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(FlowlinePalette.sheetTopRadius)),
          border: Border.all(color: FlowlinePalette.borderHairline, width: 0.8),
        ),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FlowlineSheetHandle(title: 'انتخاب کلاس برای این روز'),
              ...provider.classes.map((cls) {
                final c = FlowlinePalette.colorForKey(cls.glowColorKey);
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  leading: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: c),
                  ),
                  title: Text(cls.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    '${JalaliHelpers.toFa(cls.startTime)} تا ${JalaliHelpers.toFa(cls.endTime)}',
                    style: const TextStyle(fontSize: 12, color: FlowlinePalette.textSecondary),
                  ),
                  trailing: const Icon(Icons.add_circle_outline_rounded, size: 20, color: FlowlinePalette.textSecondary),
                  onTap: () async {
                    final ok = await provider.addSessionToDate(dateKey, cls.id, rangeType: 'custom');
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('این کلاس قبلاً برای این روز ثبت شده است.')),
                      );
                    }
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrainingBalanceStrip extends StatelessWidget {
  final Map<String, int> stats;
  const _TrainingBalanceStrip({required this.stats});

  @override
  Widget build(BuildContext context) {
    final entries = stats.entries.where((e) => e.value > 0).toList();
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: entries.map((e) {
        final color = CoachProvider.colorForSubstyle(e.key);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
            const SizedBox(width: 5),
            Text(
              '${e.key} ${JalaliHelpers.toFa(e.value)}',
              style: const TextStyle(fontSize: 11, color: FlowlinePalette.textSecondary),
            ),
          ],
        );
      }).toList(),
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
    final allGroupIds = coachClass.groups.map((g) => g.id).toList();
    final eqDone = session.equipmentChecked.length;

    return GlassCard(
      glowColor: session.completed ? FlowlinePalette.success : accent,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Clean completion toggle circle
              GestureDetector(
                onTap: () => provider.toggleSessionCompleted(session.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: session.completed ? FlowlinePalette.success : Colors.transparent,
                    border: Border.all(
                      color: session.completed ? FlowlinePalette.success : FlowlinePalette.textMuted,
                      width: 1.5,
                    ),
                  ),
                  child: session.completed
                      ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      coachClass.name,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: session.completed ? FlowlinePalette.textSecondary : FlowlinePalette.textPrimary,
                        decoration: session.completed ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${JalaliHelpers.toFa(coachClass.startTime)} تا ${JalaliHelpers.toFa(coachClass.endTime)}'
                      '${eqDone > 0 ? '  •  وسایل: ${JalaliHelpers.toFa(eqDone)}' : ''}'
                      '${session.actualMinutes > 0 ? '  •  ${JalaliHelpers.toFa(session.actualMinutes)} دقیقه' : ''}',
                      style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted),
                    ),
                  ],
                ),
              ),
              // Secondary actions cleanly tucked into overflow menu
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz_rounded, color: FlowlinePalette.textSecondary, size: 22),
                color: FlowlinePalette.obsidianSurface,
                onSelected: (val) => _handleMenu(context, provider, val),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'duration', child: Text('ثبت مدت واقعی کلاس')),
                  PopupMenuItem(value: 'equipment', child: Text('چک‌لیست وسایل')),
                  PopupMenuItem(value: 'reschedule', child: Text('جابه‌جایی سریع / جبرانی')),
                  PopupMenuItem(value: 'note', child: Text('یادداشت جلسه')),
                  PopupMenuItem(value: 'compare', child: Text('مقایسه دو پوستر')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('حذف از این روز', style: TextStyle(color: FlowlinePalette.danger)),
                  ),
                ],
              ),
            ],
          ),
          // #44 Pinned Warm-Up & Cooldown Notes
          if (coachClass.warmupNote.isNotEmpty || coachClass.cooldownNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: FlowlinePalette.borderSoft, width: 0.7),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (coachClass.warmupNote.isNotEmpty)
                    Text('گرم‌کردن: ${coachClass.warmupNote}', style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textBody)),
                  if (coachClass.cooldownNote.isNotEmpty)
                    Text('سردکردن: ${coachClass.cooldownNote}', style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textSecondary)),
                ],
              ),
            ),
          ],
          if (session.postNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              session.postNote,
              style: const TextStyle(fontSize: 12, color: FlowlinePalette.textSecondary, height: 1.5),
            ),
          ],
          const SizedBox(height: 14),
          ...coachClass.groups.map((group) {
            final pIds = session.groupPosters[group.id] ?? [];
            final posters = pIds.map(provider.findPoster).whereType<WorkoutPoster>().toList();
            final isDone = session.groupCompleted[group.id] == true;
            return _GroupSection(
              session: session,
              coachClass: coachClass,
              group: group,
              allGroupIds: allGroupIds,
              posters: posters,
              isDone: isDone,
              accent: accent,
            );
          }),
        ],
      ),
    );
  }

  Future<void> _handleMenu(BuildContext context, CoachProvider provider, String action) async {
    switch (action) {
      case 'duration':
        final dCtrl = TextEditingController(text: session.actualMinutes > 0 ? '${session.actualMinutes}' : '60');
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('ثبت مدت واقعی کلاس (دقیقه)'),
            content: TextField(controller: dCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'مثلاً 65')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
              ElevatedButton(
                onPressed: () async {
                  final mins = int.tryParse(dCtrl.text.trim()) ?? 60;
                  await provider.recordActualDuration(session.id, mins);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('ثبت'),
              ),
            ],
          ),
        );
        break;
      case 'equipment':
        await _showEquipmentSheet(context, provider);
        break;
      case 'reschedule':
        final picked = await showJalaliDatePickerSheet(
          context: context,
          initial: JalaliHelpers.parseKey(session.dateKey),
          title: 'انتخاب تاریخ جدید (جبرانی)',
        );
        if (picked != null) {
          final newKey = JalaliHelpers.toKey(picked);
          final oldKey = await provider.rescheduleSession(session.id, newKey);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          if (oldKey == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('این کلاس قبلاً در تاریخ مقصد ثبت شده است.')),
            );
          } else if (oldKey != newKey) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('جلسه به ${JalaliHelpers.formatFull(picked)} منتقل شد.'),
                action: SnackBarAction(
                  label: 'بازگشت',
                  textColor: FlowlinePalette.cyanIce,
                  onPressed: () => provider.rescheduleSession(session.id, oldKey),
                ),
              ),
            );
          }
        }
        break;
      case 'note':
        final ctrl = TextEditingController(text: session.postNote);
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('یادداشت بعد از کلاس'),
            content: TextField(controller: ctrl, maxLines: 3, decoration: const InputDecoration(hintText: 'نکات فنی یا بازخورد جلسه...')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
              ElevatedButton(
                onPressed: () async {
                  await provider.updateSessionPostNote(session.id, ctrl.text.trim());
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('ذخیره'),
              ),
            ],
          ),
        );
        break;
      case 'compare':
        final allPosters = <WorkoutPoster>[];
        for (final list in session.groupPosters.values) {
          for (final pid in list) {
            final p = provider.findPoster(pid);
            if (p != null) allPosters.add(p);
          }
        }
        if (allPosters.length < 2) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('برای مقایسه حداقل ۲ پوستر متصل لازم است.')),
          );
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SplitScreenViewer(
              groupAName: coachClass.groups.isNotEmpty ? coachClass.groups[0].name : 'پوستر ۱',
              groupAPosters: [allPosters[0]],
              groupBName: coachClass.groups.length > 1 ? coachClass.groups[1].name : 'پوستر ۲',
              groupBPosters: allPosters.sublist(1),
            ),
          ),
        );
        break;
      case 'delete':
        final removed = await provider.deleteSession(session.id);
        if (removed != null && context.mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          // #39 Undo action snackbar
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('«${coachClass.name}» از این روز حذف شد.'),
              action: SnackBarAction(
                label: 'بازگشت',
                textColor: FlowlinePalette.cyanIce,
                onPressed: () => provider.restoreSessionObject(removed),
              ),
            ),
          );
        }
        break;
    }
  }

  /// #29 Pre-Class Equipment Checklist pre-loaded with coach Ali Asadi's 18 confirmed gym items
  Future<void> _showEquipmentSheet(BuildContext context, CoachProvider provider) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Consumer<CoachProvider>(
        builder: (context, prov, _) {
          final matches = prov.sessions.where((s) => s.id == session.id);
          final current = matches.isNotEmpty ? matches.first : session;
          return Container(
            height: MediaQuery.of(context).size.height * 0.68,
            decoration: BoxDecoration(
              color: prov.amoledMode ? FlowlinePalette.amoledBlack : FlowlinePalette.sheetSurface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(FlowlinePalette.sheetTopRadius)),
              border: Border.all(color: FlowlinePalette.borderHairline, width: 0.8),
            ),
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              children: [
                FlowlineSheetHandle(
                  title: 'چک‌لیست وسایل تمرین',
                  subtitle: '${JalaliHelpers.toFa(current.equipmentChecked.length)} از ${JalaliHelpers.toFa(JalaliHelpers.gymEquipmentList.length)} مورد انتخاب شده',
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: JalaliHelpers.gymEquipmentList.map((item) {
                        final checked = current.equipmentChecked.contains(item);
                        return FilterChip(
                          label: Text(item, style: const TextStyle(fontSize: 12.5)),
                          selected: checked,
                          selectedColor: accent.withValues(alpha: 0.22),
                          checkmarkColor: accent,
                          side: BorderSide(
                            color: checked ? accent.withValues(alpha: 0.5) : FlowlinePalette.borderHairline,
                            width: 0.8,
                          ),
                          onSelected: (_) => prov.toggleEquipmentItem(current.id, item),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _GroupSection extends StatelessWidget {
  final ClassSession session;
  final CoachClass coachClass;
  final ClassGroup group;
  final List<String> allGroupIds;
  final List<WorkoutPoster> posters;
  final bool isDone;
  final Color accent;

  const _GroupSection({
    required this.session,
    required this.coachClass,
    required this.group,
    required this.allGroupIds,
    required this.posters,
    required this.isDone,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.read<CoachProvider>();
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.only(top: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: FlowlinePalette.borderSoft, width: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => provider.toggleGroupCompleted(session.id, group.id, allGroupIds),
                child: Icon(
                  isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  size: 18,
                  color: isDone ? FlowlinePalette.success : FlowlinePalette.textMuted,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  group.name,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: FlowlinePalette.textPrimary),
                ),
              ),
              // #26 PR Tracker quick button
              IconButton(
                tooltip: 'رکوردهای گروه',
                visualDensity: VisualDensity.compact,
                onPressed: () => _showPrSheet(context, provider),
                icon: const Icon(Icons.emoji_events_outlined, size: 18, color: FlowlinePalette.amberGold),
              ),
              // Attach posters button
              IconButton(
                tooltip: 'اتصال پوستر',
                visualDensity: VisualDensity.compact,
                onPressed: () => showAttachPosterSheet(
                  context,
                  sessionId: session.id,
                  groupId: group.id,
                ),
                icon: Icon(Icons.add_photo_alternate_outlined, size: 18, color: accent),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.more_vert_rounded, size: 17, color: FlowlinePalette.textMuted),
                color: FlowlinePalette.obsidianSurface,
                onSelected: (v) => _handleGroupAction(context, provider, v),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'copy_prev', child: Text('کپی از جلسه قبلی')),
                  PopupMenuItem(value: 'broadcast', child: Text('انتشار پوسترها روی بازه')),
                  PopupMenuItem(value: 'note', child: Text('یادداشت گروه')),
                  PopupMenuItem(value: 'attendance', child: Text('حضور و غیاب')),
                ],
              ),
            ],
          ),

          // #30 Injury / Mobility Limitation Banner
          if (group.injuryNote.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: FlowlinePalette.rose.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.healing_outlined, size: 13, color: FlowlinePalette.rose),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      group.injuryNote,
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFFFFD6DC)),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (posters.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 78,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: posters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final p = posters[idx];
                  final f = File(p.filePath);
                  Future<void> detachThisPoster() async {
                    final ok = await provider.removePosterFromGroup(
                      sessionId: session.id,
                      groupId: group.id,
                      posterId: p.id,
                    );
                    if (ok && context.mounted) {
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('«${p.title}» از برنامه این روز حذف شد.'),
                          action: SnackBarAction(
                            label: 'بازگشت',
                            textColor: FlowlinePalette.cyanIce,
                            onPressed: () => provider.attachPostersToGroup(
                              sessionId: session.id,
                              groupId: group.id,
                              posterIds: [p.id],
                            ),
                          ),
                        ),
                      );
                    }
                  }

                  return SizedBox(
                    width: 76,
                    height: 76,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          top: 6,
                          left: 6,
                          child: GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PosterLightbox(
                                  posters: posters,
                                  initialIndex: idx,
                                  disciplineName: provider.disciplineName,
                                  injuryNote: group.injuryNote,
                                  onRemoveFromSession: (target) async {
                                    await provider.removePosterFromGroup(
                                      sessionId: session.id,
                                      groupId: group.id,
                                      posterId: target.id,
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('«${target.title}» از برنامه این روز حذف شد.'),
                                          action: SnackBarAction(
                                            label: 'بازگشت',
                                            textColor: FlowlinePalette.cyanIce,
                                            onPressed: () => provider.attachPostersToGroup(
                                              sessionId: session.id,
                                              groupId: group.id,
                                              posterIds: [target.id],
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ),
                            ),
                            onLongPress: detachThisPoster,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: f.existsSync()
                                  ? Image.file(f, fit: BoxFit.cover)
                                  : Container(
                                      color: FlowlinePalette.glassFillStrong,
                                      child: const Icon(Icons.image_not_supported_outlined, size: 18),
                                    ),
                            ),
                          ),
                        ),
                        // Crisp 1-tap remove badge to detach a wrongly uploaded poster from this session
                        Positioned(
                          top: 0,
                          left: 0,
                          child: Tooltip(
                            message: 'حذف پوستر از این روز',
                            child: GestureDetector(
                              onTap: detachThisPoster,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: FlowlinePalette.danger,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: FlowlinePalette.obsidian, width: 1.5),
                                ),
                                child: const Icon(Icons.close_rounded, size: 13, color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _handleGroupAction(BuildContext context, CoachProvider provider, String action) async {
    switch (action) {
      case 'copy_prev':
        final copied = await provider.copyPreviousSessionToGroup(
          currentDateKey: session.dateKey,
          currentSessionId: session.id,
          classId: coachClass.id,
          groupId: group.id,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(copied > 0 ? '${JalaliHelpers.toFa(copied)} پوستر از جلسه قبل کپی شد.' : 'جلسه قبلی با پوستر یافت نشد.')),
          );
        }
        break;
      case 'broadcast':
        if (posters.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ابتدا حداقل یک پوستر به این گروه متصل کنید.')),
          );
          return;
        }
        await showBroadcastPosterSheet(
          context,
          classId: coachClass.id,
          groupId: group.id,
          posterIds: posters.map((p) => p.id).toList(),
        );
        break;
      case 'note':
        final ctrl = TextEditingController();
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('یادداشت ${group.name}'),
            content: TextField(controller: ctrl, maxLines: 2, decoration: const InputDecoration(hintText: 'یادداشت جدید...')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بستن')),
              ElevatedButton(
                onPressed: () async {
                  if (ctrl.text.trim().isNotEmpty) {
                    await provider.addGroupNote(session.id, group.id, ctrl.text.trim());
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('ثبت'),
              ),
            ],
          ),
        );
        break;
      case 'attendance':
        if (group.members.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ابتدا در تب «کلاس‌ها» اعضا را به این گروه اضافه کنید.')),
          );
          return;
        }
        await showModalBottomSheet<void>(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (_) => Consumer<CoachProvider>(
            builder: (context, prov, _) {
              final matches = prov.sessions.where((s) => s.id == session.id);
              final cur = matches.isNotEmpty ? matches.first : session;
              final present = cur.groupAttendance[group.id] ?? [];
              return Container(
                decoration: BoxDecoration(
                  color: prov.amoledMode ? FlowlinePalette.amoledBlack : FlowlinePalette.sheetSurface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(FlowlinePalette.sheetTopRadius)),
                  border: Border.all(color: FlowlinePalette.borderHairline, width: 0.8),
                ),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FlowlineSheetHandle(
                        title: 'حضور و غیاب ${group.name}',
                        subtitle: '${JalaliHelpers.toFa(present.length)} از ${JalaliHelpers.toFa(group.members.length)} حاضر',
                      ),
                      ...group.members.map((m) {
                        final isPresent = present.contains(m);
                        return CheckboxListTile(
                          value: isPresent,
                          activeColor: FlowlinePalette.success,
                          title: Text(m, style: const TextStyle(fontSize: 13.5)),
                          onChanged: (_) => prov.toggleAttendance(cur.id, group.id, m),
                        );
                      }),
                    ],
                  ),
                ),
              );
            },
          ),
        );
        break;
    }
  }

  /// #26 Group Key Records / PR Tracker Sheet
  Future<void> _showPrSheet(BuildContext context, CoachProvider provider) async {
    final metricCtrl = TextEditingController();
    final valueCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'تکرار');
    final noteCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Consumer<CoachProvider>(
          builder: (context, prov, _) {
            final recs = prov.prRecordsForGroup(coachClass.id, group.id);
            return Container(
              height: MediaQuery.of(context).size.height * 0.72,
              decoration: BoxDecoration(
                color: prov.amoledMode ? FlowlinePalette.amoledBlack : FlowlinePalette.sheetSurface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(FlowlinePalette.sheetTopRadius)),
                border: Border.all(color: FlowlinePalette.borderHairline, width: 0.8),
              ),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                children: [
                  FlowlineSheetHandle(
                    title: 'رکوردهای ${group.name}',
                    subtitle: 'ثبت و مقایسه روند پیشرفت گروه',
                  ),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(controller: metricCtrl, decoration: const InputDecoration(hintText: 'مثلاً: اسکوات')),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: valueCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(hintText: 'عدد'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(controller: unitCtrl, decoration: const InputDecoration(hintText: 'واحد')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(controller: noteCtrl, decoration: const InputDecoration(hintText: 'یادداشت کوتاه (اختیاری)')),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          final m = metricCtrl.text.trim();
                          final v = double.tryParse(valueCtrl.text.trim());
                          if (m.isEmpty || v == null) return;
                          await prov.addPrRecord(
                            classId: coachClass.id,
                            groupId: group.id,
                            metric: m,
                            value: v,
                            unit: unitCtrl.text.trim().isEmpty ? 'تکرار' : unitCtrl.text.trim(),
                            dateKey: session.dateKey,
                            note: noteCtrl.text.trim(),
                          );
                          metricCtrl.clear();
                          valueCtrl.clear();
                          noteCtrl.clear();
                        },
                        child: const Text('ثبت'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: recs.isEmpty
                        ? const FlowlineEmptyState(
                            icon: Icons.emoji_events_outlined,
                            title: 'هنوز رکوردی ثبت نشده',
                            subtitle: 'اولین بنچمارک این گروه را از بالا ثبت کنید',
                          )
                        : ListView.separated(
                            itemCount: recs.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final r = recs[i];
                              final delta = prov.prDeltaFor(r);
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                decoration: BoxDecoration(
                                  color: FlowlinePalette.glassFill,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: FlowlinePalette.borderSoft, width: 0.8),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${r.metric}: ${JalaliHelpers.toFa(r.value.toString())} ${r.unit}',
                                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                                          ),
                                          Text(
                                            '${JalaliHelpers.toFa(r.dateKey)}${r.note.isNotEmpty ? ' • ${r.note}' : ''}',
                                            style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (delta != null && delta != 0)
                                      FlowlinePill(
                                        label: '${delta > 0 ? '+' : ''}${JalaliHelpers.toFa(delta.toStringAsFixed(1))}',
                                        color: delta > 0 ? FlowlinePalette.success : FlowlinePalette.danger,
                                      ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: FlowlinePalette.textMuted),
                                      onPressed: () => prov.deletePrRecord(r.id),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

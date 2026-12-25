import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';
import 'glass_card.dart';

class FlowlineCalendarGrid extends StatelessWidget {
  final CoachProvider provider;

  const FlowlineCalendarGrid({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final vm = provider.visibleMonth;
    final firstDay = Jalali(vm.year, vm.month, 1);
    final monthLen = firstDay.monthLength;
    final startOffset = JalaliHelpers.iranianWeekdayIndex(firstDay);
    final today = Jalali.now();
    final todayKey = JalaliHelpers.toKey(today);
    final selectedKey = provider.selectedDateKey;
    final accent = provider.currentCustomGlowColor;
    final weekMode = provider.weekStripMode;

    // Week strip dates centered around selectedDate's Iranian week (Sat..Fri)
    final weekStart = provider.selectedDate.addDays(
      -JalaliHelpers.iranianWeekdayIndex(provider.selectedDate),
    );
    final weekDates = List.generate(7, (i) => weekStart.addDays(i));

    return GestureDetector(
      // #24 Swipe left/right to switch Jalali months smoothly (RTL aware)
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v < -280) {
          provider.nextMonth();
        } else if (v > 280) {
          provider.prevMonth();
        }
      },
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
        child: Column(
          children: [
            // Clean Header Row
            Row(
              children: [
                IconButton(
                  onPressed: provider.prevMonth,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_right_rounded, color: FlowlinePalette.textSecondary, size: 22),
                  tooltip: 'ماه قبل',
                ),
                Expanded(
                  child: Column(
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        switchInCurve: Curves.easeOutCubic,
                        child: Text(
                          JalaliHelpers.formatMonthYear(vm),
                          key: ValueKey('${vm.year}-${vm.month}'),
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: FlowlinePalette.textPrimary,
                            height: 1.35,
                          ),
                        ),
                      ),
                      Text(
                        JalaliHelpers.formatGregorianMonthRange(vm.year, vm.month),
                        style: const TextStyle(
                          fontSize: 11,
                          color: FlowlinePalette.textMuted,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                // #23 Compact Week Strip toggle pill
                GestureDetector(
                  onTap: () => provider.setWeekStripMode(!weekMode),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: weekMode ? 0.1 : 0.045),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: weekMode ? accent.withValues(alpha: 0.4) : FlowlinePalette.borderSoft,
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      weekMode ? 'ماهانه' : 'هفتگی',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: weekMode ? accent : FlowlinePalette.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: provider.nextMonth,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_left_rounded, color: FlowlinePalette.textSecondary, size: 22),
                  tooltip: 'ماه بعد',
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Weekday names
            Row(
              children: List.generate(7, (i) {
                return Expanded(
                  child: Center(
                    child: Text(
                      JalaliHelpers.weekdaysShort[i],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: i == 6
                            ? FlowlinePalette.danger.withValues(alpha: 0.85)
                            : FlowlinePalette.textMuted,
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            // Smooth transition between Monthly Grid and Compact Week Strip (#23)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              child: weekMode
                  ? Row(
                      key: ValueKey('week-${JalaliHelpers.toKey(weekStart)}'),
                      children: weekDates.map((date) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2.5),
                            child: SizedBox(
                              height: 52,
                              child: _DayCell(
                                date: date,
                                provider: provider,
                                isSelected: JalaliHelpers.toKey(date) == selectedKey,
                                isToday: JalaliHelpers.toKey(date) == todayKey,
                                accent: accent,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    )
                  : GridView.builder(
                      key: ValueKey('month-${vm.year}-${vm.month}'),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 4,
                        childAspectRatio: 0.96,
                      ),
                      itemCount: startOffset + monthLen,
                      itemBuilder: (context, index) {
                        if (index < startOffset) {
                          return const SizedBox.shrink();
                        }
                        final day = index - startOffset + 1;
                        final date = Jalali(vm.year, vm.month, day);
                        final key = JalaliHelpers.toKey(date);
                        return _DayCell(
                          date: date,
                          provider: provider,
                          isSelected: key == selectedKey,
                          isToday: key == todayKey,
                          accent: accent,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final Jalali date;
  final CoachProvider provider;
  final bool isSelected;
  final bool isToday;
  final Color accent;

  const _DayCell({
    required this.date,
    required this.provider,
    required this.isSelected,
    required this.isToday,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final key = JalaliHelpers.toKey(date);
    final isFriday = date.weekDay == 7;
    final offHoliday = JalaliHelpers.getOfficialHoliday(date);
    final customHoliday = provider.customHolidays[key];
    final daySessions = provider.sessionsForKey(key);
    final styleColors = provider.styleColorsForDate(key);
    final hasFatigue = provider.hasConsecutiveFatigue(key);
    final allDone = daySessions.isNotEmpty && daySessions.every((s) => s.completed);

    Color textColor = FlowlinePalette.textPrimary;
    if (isSelected) {
      textColor = Colors.white;
    } else if (isFriday || offHoliday != null) {
      textColor = FlowlinePalette.danger;
    } else if (customHoliday != null) {
      textColor = FlowlinePalette.amberGold;
    }

    // Visual Restraint: soft glowing halo ONLY behind selected date!
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => provider.selectDate(date),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        constraints: const BoxConstraints(minHeight: 44),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isSelected
              ? accent.withValues(alpha: 0.90)
              : isToday
                  ? Colors.white.withValues(alpha: 0.055)
                  : Colors.transparent,
          border: isSelected
              ? Border.all(color: Colors.white.withValues(alpha: 0.28), width: 0.9)
              : isToday
                  ? Border.all(color: accent.withValues(alpha: 0.55), width: 1.0)
                  : null,
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.42),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  JalaliHelpers.toFa(date.day),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected || isToday ? FontWeight.w700 : FontWeight.w500,
                    color: textColor,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 5,
                  child: styleColors.isNotEmpty
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: styleColors
                              .take(3)
                              .map((c) => Container(
                                    width: 4,
                                    height: 4,
                                    margin: const EdgeInsets.symmetric(horizontal: 1.2),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isSelected ? Colors.white : c,
                                    ),
                                  ))
                              .toList(),
                        )
                      : daySessions.isNotEmpty
                          ? Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? Colors.white
                                    : allDone
                                        ? FlowlinePalette.success
                                        : accent,
                              ),
                            )
                          : const SizedBox.shrink(),
                ),
              ],
            ),
            // #27 Subtle fatigue warning dot on top-left corner
            if (hasFatigue && !isSelected)
              Positioned(
                top: 4,
                left: 5,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: FlowlinePalette.amberGold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

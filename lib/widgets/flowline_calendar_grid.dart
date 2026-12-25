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
    final moodAccent = FlowlinePalette.accentForMood(provider.currentMood);

    return GlassCard(
      glowColor: moodAccent,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      child: Column(
        children: [
          // Header Row
          Row(
            children: [
              IconButton(
                onPressed: provider.prevMonth,
                icon: const Icon(Icons.chevron_right_rounded, color: FlowlinePalette.textPrimary),
                tooltip: 'ماه قبل',
              ),
              Expanded(
                child: Column(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      child: Text(
                        JalaliHelpers.formatMonthYear(vm),
                        key: ValueKey('${vm.year}-${vm.month}'),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: FlowlinePalette.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      JalaliHelpers.formatGregorianMonthRange(vm.year, vm.month),
                      style: const TextStyle(
                        fontSize: 11,
                        color: FlowlinePalette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: provider.goToday,
                style: TextButton.styleFrom(
                  foregroundColor: moodAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  backgroundColor: moodAccent.withValues(alpha: 0.14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                child: const Text('امروز', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
              ),
              IconButton(
                onPressed: provider.nextMonth,
                icon: const Icon(Icons.chevron_left_rounded, color: FlowlinePalette.textPrimary),
                tooltip: 'ماه بعد',
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Iranian Weekdays (Saturday -> Friday)
          Row(
            children: List.generate(7, (i) {
              return Expanded(
                child: Center(
                  child: Text(
                    JalaliHelpers.weekdaysShort[i],
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: i == 6 ? FlowlinePalette.danger : FlowlinePalette.textSecondary,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),

          // Grid of Days
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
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
              final isSelected = key == selectedKey;
              final isToday = key == todayKey;
              final isFriday = date.weekDay == 7;
              final offHoliday = JalaliHelpers.getOfficialHoliday(date);
              final customHoliday = provider.customHolidays[key];
              final daySessions = provider.sessionsForKey(key);
              final mood = provider.moodForDate(date);
              final tileGlow = FlowlinePalette.accentForMood(mood);

              final allDone = daySessions.isNotEmpty && daySessions.every((s) => s.completed);
              final hasPosters = daySessions.any((s) => s.totalPostersCount > 0);

              Color textColor = FlowlinePalette.textPrimary;
              if (isSelected) {
                textColor = Colors.white;
              } else if (isFriday || offHoliday != null) {
                textColor = FlowlinePalette.danger;
              } else if (customHoliday != null) {
                textColor = FlowlinePalette.amberGold;
              }

              return GestureDetector(
                onTap: () => provider.selectDate(date),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(13),
                    color: isSelected
                        ? tileGlow.withValues(alpha: 0.86)
                        : offHoliday != null
                            ? FlowlinePalette.danger.withValues(alpha: 0.11)
                            : customHoliday != null
                                ? FlowlinePalette.amberGold.withValues(alpha: 0.11)
                                : Colors.white.withValues(alpha: 0.035),
                    border: Border.all(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.5)
                          : isToday
                              ? moodAccent.withValues(alpha: 0.7)
                              : Colors.white.withValues(alpha: 0.05),
                      width: isSelected || isToday ? 1.2 : 0.8,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: tileGlow.withValues(alpha: 0.55),
                              blurRadius: 14,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        JalaliHelpers.toFa(day),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      SizedBox(
                        height: 6,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (daySessions.isNotEmpty)
                              Container(
                                width: daySessions.length >= 2 ? 10 : 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  color: isSelected
                                      ? Colors.white
                                      : allDone
                                          ? FlowlinePalette.success
                                          : daySessions.length >= 2
                                              ? FlowlinePalette.amberGold
                                              : FlowlinePalette.indigo,
                                ),
                              ),
                            if (hasPosters) ...[
                              const SizedBox(width: 2.5),
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected ? Colors.white : FlowlinePalette.cyanIce,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

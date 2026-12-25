import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import '../models/coach_extras.dart';
import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';
import 'glass_card.dart';
import 'mini_progress_chart.dart';

/// Collection of sleek Flowline bottom sheets for v3.0 features 41, 46–50, 54, 59, 60
class CoachToolsSheets {
  const CoachToolsSheets._();

  static BoxDecoration _sheetDeco(bool amoled) => BoxDecoration(
        color: amoled ? FlowlinePalette.amoledBlack : FlowlinePalette.sheetSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(FlowlinePalette.sheetTopRadius)),
        border: Border.all(color: FlowlinePalette.borderHairline, width: 0.8),
      );

  /// #41 Equipment Swap List
  static Future<void> showEquipmentSwaps(BuildContext context, bool amoled) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.68,
        decoration: _sheetDeco(amoled),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          children: [
            const FlowlineSheetHandle(
              title: 'جایگزین وسایل تمرین',
              subtitle: 'اگر وسیله‌ای در باشگاه اشغال یا خراب بود',
            ),
            Expanded(
              child: ListView.separated(
                itemCount: JalaliHelpers.equipmentSwaps.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final entry = JalaliHelpers.equipmentSwaps.entries.elementAt(i);
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: FlowlinePalette.glassFill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: FlowlinePalette.borderSoft, width: 0.8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.key, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: entry.value
                              .map((alt) => FlowlinePill(label: alt, color: FlowlinePalette.cyanIce))
                              .toList(),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// #54 Gym Equipment Health & Inventory Tracker (pre-seeded with 18 confirmed items)
  static Future<void> showEquipmentInventory(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Consumer<CoachProvider>(
        builder: (context, prov, _) => Container(
          height: MediaQuery.of(context).size.height * 0.78,
          decoration: _sheetDeco(prov.amoledMode),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            children: [
              FlowlineSheetHandle(
                title: 'سلامت و موجودی وسایل',
                subtitle: '${JalaliHelpers.toFa(prov.damagedEquipmentCount)} مورد نیازمند تعویض/بررسی',
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: prov.equipmentInventory.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final item = prov.equipmentInventory[i];
                    final bad = item.needsReplacement;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: FlowlinePalette.glassFill,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: bad ? FlowlinePalette.rose.withValues(alpha: 0.35) : FlowlinePalette.borderSoft,
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                                if (item.note.isNotEmpty)
                                  Text(
                                    item.note,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: bad ? FlowlinePalette.rose : FlowlinePalette.textMuted,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => prov.toggleEquipmentStatus(item.id),
                            child: FlowlinePill(
                              label: bad ? 'نیاز به تعویض' : 'سالم',
                              color: bad ? FlowlinePalette.rose : FlowlinePalette.success,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.edit_note_rounded, size: 19, color: FlowlinePalette.textSecondary),
                            onPressed: () async {
                              final ctrl = TextEditingController(text: item.note);
                              await showDialog<void>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: Text('یادداشت ${item.name}'),
                                  content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'مثلاً: ۲ تا پاره شده')),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بستن')),
                                    ElevatedButton(
                                      onPressed: () async {
                                        await prov.updateEquipmentNote(item.id, ctrl.text.trim());
                                        if (ctx.mounted) Navigator.pop(ctx);
                                      },
                                      child: const Text('ذخیره'),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// #46 Member Profiles + #47 Monthly Attendance % + #48 Missed 2x Motivation + #49 Templates + #50 Progress Chart
  static Future<void> showMembersHub(BuildContext context) {
    final nameCtrl = TextEditingController();
    final ageCtrl = TextEditingController();
    final goalCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Consumer<CoachProvider>(
          builder: (context, prov, _) {
            final vm = prov.visibleMonth;
            final missed = prov.missedConsecutiveMembers();
            final chartSeries = prov.prSeriesForMetric('');
            return Container(
              height: MediaQuery.of(context).size.height * 0.84,
              decoration: _sheetDeco(prov.amoledMode),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                children: [
                  const FlowlineSheetHandle(
                    title: 'هنرجویان، حضور و انگیزه',
                    subtitle: 'پروفایل کوتاه، درصد حضور ماهانه و پیام‌های آماده',
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        // #48 Missed 2 consecutive sessions motivation banner
                        if (missed.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: FlowlinePalette.amberGold.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: FlowlinePalette.amberGold.withValues(alpha: 0.25), width: 0.8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'غایب ۲ جلسه متوالی — ارسال پیام انگیزشی',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: FlowlinePalette.amberGold),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: missed
                                      .map((m) => ActionChip(
                                            label: Text(m, style: const TextStyle(fontSize: 11.5)),
                                            avatar: const Icon(Icons.send_rounded, size: 13),
                                            onPressed: () => Share.share(JalaliHelpers.missedMotivationTemplate(m)),
                                          ))
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        // #50 Individual/PR Progress Line Chart (CustomPainter)
                        const Text('نمودار روند رکوردها', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        MiniProgressChart(points: chartSeries),
                        const SizedBox(height: 16),
                        // Quick Add Member Profile (#46)
                        const Text('افزودن پروفایل هنرجو', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(flex: 2, child: TextField(controller: nameCtrl, decoration: const InputDecoration(hintText: 'نام کامل', isDense: true))),
                            const SizedBox(width: 8),
                            Expanded(child: TextField(controller: ageCtrl, decoration: const InputDecoration(hintText: 'سن', isDense: true))),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: TextField(controller: goalCtrl, decoration: const InputDecoration(hintText: 'هدف تمرینی', isDense: true))),
                            const SizedBox(width: 8),
                            Expanded(child: TextField(controller: phoneCtrl, decoration: const InputDecoration(hintText: 'تماس اضطراری', isDense: true))),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () async {
                            final name = nameCtrl.text.trim();
                            if (name.isEmpty) return;
                            await prov.upsertMemberProfile(
                              MemberProfile(
                                id: 'mem_${const Uuid().v4()}',
                                name: name,
                                age: ageCtrl.text.trim(),
                                goal: goalCtrl.text.trim(),
                                emergencyContact: phoneCtrl.text.trim(),
                              ),
                            );
                            nameCtrl.clear();
                            ageCtrl.clear();
                            goalCtrl.clear();
                            phoneCtrl.clear();
                          },
                          child: const Text('ذخیره پروفایل'),
                        ),
                        const SizedBox(height: 16),
                        if (prov.memberProfiles.isEmpty)
                          const FlowlineEmptyState(
                            icon: Icons.people_outline_rounded,
                            title: 'پروفایلی ثبت نشده',
                            subtitle: 'اطلاعات کوتاه هنرجویان را از فرم بالا اضافه کنید',
                          )
                        else
                          ...prov.memberProfiles.map((m) {
                            final att = prov.memberMonthlyAttendance(m.name, vm.year, vm.month);
                            final lowAtt = att.total > 0 && att.percent < 60;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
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
                                          '${m.name}${m.age.isNotEmpty ? ' (${JalaliHelpers.toFa(m.age)} سال)' : ''}',
                                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                                        ),
                                        Text(
                                          [
                                            if (m.goal.isNotEmpty) m.goal,
                                            if (m.emergencyContact.isNotEmpty) 'اضطراری: ${m.emergencyContact}',
                                            if (att.total > 0) 'حضور ماه: ${JalaliHelpers.toFa(att.percent)}٪',
                                          ].join(' • '),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: lowAtt ? FlowlinePalette.danger : FlowlinePalette.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  // #49 Ready-to-Share Birthday & End-of-Month Thank-You menu
                                  PopupMenuButton<String>(
                                    icon: const Icon(Icons.send_outlined, size: 18, color: FlowlinePalette.cyanIce),
                                    color: FlowlinePalette.obsidianSurface,
                                    onSelected: (v) {
                                      if (v == 'bday') {
                                        Share.share(JalaliHelpers.birthdayTemplate(m.name));
                                      } else if (v == 'month') {
                                        Share.share(JalaliHelpers.endOfMonthTemplate(m.name, JalaliHelpers.monthsFa[vm.month - 1]));
                                      } else if (v == 'del') {
                                        prov.deleteMemberProfile(m.id);
                                      }
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'bday', child: Text('پیام تبریک تولد')),
                                      PopupMenuItem(value: 'month', child: Text('پیام قدردانی پایان ماه')),
                                      PopupMenuItem(value: 'del', child: Text('حذف', style: TextStyle(color: FlowlinePalette.danger))),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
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

  /// #59 Program Change History Log
  static Future<void> showChangeLog(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Consumer<CoachProvider>(
        builder: (context, prov, _) => Container(
          height: MediaQuery.of(context).size.height * 0.65,
          decoration: _sheetDeco(prov.amoledMode),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            children: [
              const FlowlineSheetHandle(
                title: 'تاریخچه تغییرات برنامه',
                subtitle: 'ثبت خودکار تغییرات پوسترها و گروه‌ها',
              ),
              Expanded(
                child: prov.changeLogs.isEmpty
                    ? const FlowlineEmptyState(
                        icon: Icons.history_rounded,
                        title: 'تغییری ثبت نشده',
                        subtitle: 'با اتصال یا تغییر پوستر در گروه‌ها اینجا ثبت می‌شود',
                      )
                    : ListView.separated(
                        itemCount: prov.changeLogs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final l = prov.changeLogs[i];
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: FlowlinePalette.glassFill,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: FlowlinePalette.borderSoft, width: 0.8),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(l.summary, style: const TextStyle(fontSize: 13)),
                                ),
                                Text(
                                  JalaliHelpers.toFa(l.dateKey),
                                  style: const TextStyle(fontSize: 11, color: FlowlinePalette.textMuted),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// #60 Side-by-Side 2-Week Comparison View
  static Future<void> showTwoWeekComparison(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Consumer<CoachProvider>(
        builder: (context, prov, _) {
          final c = prov.twoWeekComparison();
          final styles = ['قدرتی', 'هوازی', 'فانکشنال', 'موبیلیتی'];
          return Container(
            decoration: _sheetDeco(prov.amoledMode),
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FlowlineSheetHandle(
                    title: 'مقایسه دو هفته متوالی',
                    subtitle: 'حجم جلسات و تعادل سبک‌های تمرینی',
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _CompareCard(
                          title: 'هفته قبل',
                          sessions: c.prevWeekSessions,
                          posters: c.prevWeekPosters,
                          color: FlowlinePalette.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _CompareCard(
                          title: 'هفته جاری',
                          sessions: c.thisWeekSessions,
                          posters: c.thisWeekPosters,
                          color: prov.currentCustomGlowColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...styles.map((st) {
                    final prev = c.prevWeekStyles[st] ?? 0;
                    final cur = c.thisWeekStyles[st] ?? 0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SizedBox(width: 72, child: Text(st, style: const TextStyle(fontSize: 12.5))),
                          Text('${JalaliHelpers.toFa(prev)} ← ${JalaliHelpers.toFa(cur)}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: FlowlinePalette.cyanIce)),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CompareCard extends StatelessWidget {
  final String title;
  final int sessions;
  final int posters;
  final Color color;

  const _CompareCard({
    required this.title,
    required this.sessions,
    required this.posters,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FlowlinePalette.glassFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 0.8),
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
          const SizedBox(height: 8),
          Text('${JalaliHelpers.toFa(sessions)} جلسه', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('${JalaliHelpers.toFa(posters)} پوستر', style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted)),
        ],
      ),
    );
  }
}

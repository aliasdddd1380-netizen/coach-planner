import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../services/notification_service.dart';
import '../services/report_service.dart';
import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';
import '../widgets/branding_card_sheet.dart';
import '../widgets/coach_tools_sheets.dart';
import '../widgets/glass_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _discCtrl = TextEditingController();

  @override
  void dispose() {
    _discCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CoachProvider>();
    final accent = provider.currentCustomGlowColor;
    final overdueCount = provider.overdueTuitionCount;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          FlowlinePalette.screenPadH,
          14,
          FlowlinePalette.screenPadH,
          110,
        ),
        children: [
          const Text(
            'تنظیمات',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: FlowlinePalette.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 16),

          // #20 Weekly Backup Reminder Banner
          if (provider.isBackupOverdue) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: FlowlinePalette.amberGold.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: FlowlinePalette.amberGold.withValues(alpha: 0.25), width: 0.8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, size: 18, color: FlowlinePalette.amberGold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      provider.daysSinceLastBackup < 0
                          ? 'پیشنهاد می‌شود برای امنیت اطلاعات یک نسخه پشتیبان بگیرید.'
                          : '${JalaliHelpers.toFa(provider.daysSinceLastBackup)} روز از آخرین بکاپ گذشته است.',
                      style: const TextStyle(fontSize: 12, color: Color(0xFFFFE5B4)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: FlowlinePalette.cardGap),
          ],

          // Appearance & Security Card (#21 AMOLED + #38 PIN Lock)
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(Icons.pan_tool_alt_outlined, color: accent, size: 21),
                  title: const Text('حالت یک‌دستی (One-Hand)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text('پایین‌تر آوردن دکمه‌ها برای دسترسی آسان شست', style: TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted)),
                  value: provider.oneHandMode,
                  onChanged: provider.setOneHandMode,
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(Icons.contrast_rounded, color: accent, size: 21),
                  title: const Text('تم مشکی مطلق (AMOLED)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text('مصرف باتری کمتر و کنتراست عمیق', style: TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted)),
                  value: provider.amoledMode,
                  onChanged: provider.setAmoledMode,
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.lock_outline_rounded, color: provider.hasPin ? FlowlinePalette.success : FlowlinePalette.textSecondary, size: 21),
                  title: const Text('قفل رمز ۴ رقمی برنامه', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    provider.hasPin ? 'فعال است' : 'غیرفعال',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: provider.hasPin ? FlowlinePalette.success : FlowlinePalette.textMuted,
                    ),
                  ),
                  trailing: provider.hasPin
                      ? Wrap(
                          spacing: 4,
                          children: [
                            TextButton(
                              onPressed: () => provider.lockApp(),
                              child: const Text('قفل الآن', style: TextStyle(fontSize: 12)),
                            ),
                            TextButton(
                              onPressed: () => provider.clearPin(),
                              child: const Text('حذف', style: TextStyle(fontSize: 12, color: FlowlinePalette.danger)),
                            ),
                          ],
                        )
                      : OutlinedButton(
                          onPressed: () => _setupPinDialog(context, provider),
                          child: const Text('تنظیم', style: TextStyle(fontSize: 12)),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: FlowlinePalette.cardGap),

          // Coaching Suite Card (#41, #42, #46-50, #53, #54, #59, #60)
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.people_outline_rounded, color: FlowlinePalette.indigo, size: 21),
                  title: const Text('هنرجویان، حضور و نمودار پیشرفت', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text('پروفایل، درصد حضور، پیام تبریک/انگیزشی', style: TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted)),
                  trailing: const Icon(Icons.chevron_left_rounded, color: FlowlinePalette.textMuted),
                  onTap: () => CoachToolsSheets.showMembersHub(context),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.handyman_outlined, color: FlowlinePalette.amberGold, size: 21),
                  title: const Text('سلامت و موجودی وسایل باشگاه', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    '${JalaliHelpers.toFa(provider.damagedEquipmentCount)} مورد نیازمند تعویض/بررسی',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: provider.damagedEquipmentCount > 0 ? FlowlinePalette.rose : FlowlinePalette.textMuted,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_left_rounded, color: FlowlinePalette.textMuted),
                  onTap: () => CoachToolsSheets.showEquipmentInventory(context),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.swap_horiz_rounded, color: FlowlinePalette.cyanIce, size: 21),
                  title: const Text('جایگزین وسایل تمرین', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text('حرکات جایگزین در زمان شلوغی باشگاه', style: TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted)),
                  trailing: const Icon(Icons.chevron_left_rounded, color: FlowlinePalette.textMuted),
                  onTap: () => CoachToolsSheets.showEquipmentSwaps(context, provider.amoledMode),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.compare_arrows_rounded, color: FlowlinePalette.violet, size: 21),
                  title: const Text('مقایسه دو هفته متوالی', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_left_rounded, color: FlowlinePalette.textMuted),
                  onTap: () => CoachToolsSheets.showTwoWeekComparison(context),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history_rounded, color: FlowlinePalette.textSecondary, size: 21),
                  title: const Text('تاریخچه تغییرات برنامه', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_left_rounded, color: FlowlinePalette.textMuted),
                  onTap: () => CoachToolsSheets.showChangeLog(context),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.badge_outlined, color: FlowlinePalette.emerald, size: 21),
                  title: const Text('کارت معرفی برند مربی (PNG)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.share_outlined, size: 18, color: FlowlinePalette.textSecondary),
                  onTap: () => BrandingCardSheet.show(context, provider),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.self_improvement_rounded, color: FlowlinePalette.cyanIce, size: 21),
                  title: const Text('دوره یادآوری هفته ریکاوری (Deload)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  trailing: DropdownButton<int>(
                    value: provider.deloadEveryWeeks,
                    dropdownColor: FlowlinePalette.obsidianSurface,
                    underline: const SizedBox.shrink(),
                    items: const [4, 5, 6]
                        .map((w) => DropdownMenuItem(value: w, child: Text('هر ${JalaliHelpers.toFa(w)} هفته')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) provider.setDeloadEveryWeeks(v);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: FlowlinePalette.cardGap),

          // Management Tools Card (#32 Tuition, #33 Lunar Holidays, #40 Printable Report)
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.payments_outlined, color: FlowlinePalette.emerald, size: 21),
                  title: const Text('شهریه و یادآور تمدید', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    overdueCount > 0
                        ? '${JalaliHelpers.toFa(overdueCount)} مورد معوق یا نیازمند تمدید'
                        : '${JalaliHelpers.toFa(provider.tuitionRecords.length)} رکورد ثبت‌شده',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: overdueCount > 0 ? FlowlinePalette.danger : FlowlinePalette.textMuted,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_left_rounded, color: FlowlinePalette.textMuted),
                  onTap: () => _showTuitionSheet(context, provider),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.nights_stay_outlined, color: FlowlinePalette.cyanIce, size: 21),
                  title: const Text('بسته تعطیلات قمری (۱۴۰۴–۱۴۰۶)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text('افزودن با یک لمس (±۱ روز قابل ویرایش)', style: TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted)),
                  trailing: OutlinedButton(
                    onPressed: () async {
                      final added = await provider.applyLunarHolidayPack();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(added > 0 ? '${JalaliHelpers.toFa(added)} تعطیلی قمری اضافه شد.' : 'همه تعطیلات قبلاً ثبت شده‌اند.'),
                          ),
                        );
                      }
                    },
                    child: const Text('افزودن', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.description_outlined, color: FlowlinePalette.amberGold, size: 21),
                  title: const Text('گزارش چاپی ماهانه (HTML)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    'خلاصه ماه ${JalaliHelpers.monthsFa[provider.visibleMonth.month - 1]} برای چاپ یا اشتراک',
                    style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted),
                  ),
                  trailing: const Icon(Icons.share_outlined, size: 19, color: FlowlinePalette.textSecondary),
                  onTap: () async {
                    final vm = provider.visibleMonth;
                    final file = await ReportService.generateMonthlyHtmlReport(
                      year: vm.year,
                      month: vm.month,
                      sessions: provider.sessions,
                      classes: provider.classes,
                      styleBreakdown: provider.monthlyStyleBreakdown(vm.year, vm.month),
                      prRecords: provider.prRecords,
                    );
                    await Share.shareXFiles(
                      [XFile(file.path)],
                      text: 'گزارش ماهانه مربی علی اسدی - ${JalaliHelpers.monthsFa[vm.month - 1]} ${JalaliHelpers.toFa(vm.year)}',
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: FlowlinePalette.cardGap),

          // Disciplines & Sub-styles
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('رشته‌ها و سبک‌های تمرینی', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _discCtrl,
                        decoration: const InputDecoration(hintText: 'نام رشته جدید (مثلاً: تی‌آرایکس)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
                      onPressed: () async {
                        final name = _discCtrl.text.trim();
                        if (name.isEmpty) return;
                        await provider.addDiscipline(name);
                        _discCtrl.clear();
                      },
                      child: const Text('افزودن'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ...provider.disciplines.map((d) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: Colors.white.withValues(alpha: 0.03),
                        border: Border.all(color: FlowlinePalette.borderSoft, width: 0.8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(d.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))),
                              TextButton(
                                onPressed: () => _addSubstyleDialog(context, provider, d.id, d.name),
                                child: const Text('+ سبک', style: TextStyle(fontSize: 11.5)),
                              ),
                              if (provider.disciplines.length > 1)
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => provider.deleteDiscipline(d.id),
                                  icon: const Icon(Icons.delete_outline_rounded, size: 17, color: FlowlinePalette.danger),
                                ),
                            ],
                          ),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: d.substyles
                                .map((s) => InputChip(
                                      label: Text(s, style: const TextStyle(fontSize: 11.5)),
                                      onDeleted: () => provider.removeSubstyle(d.id, s),
                                      deleteIconColor: FlowlinePalette.danger,
                                    ))
                                .toList(),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: FlowlinePalette.cardGap),

          // Notification Permission
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.notifications_none_rounded, color: accent, size: 22),
              title: const Text('مجوز اعلان‌های محلی', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: const Text('یادآور کلاس و وضعیت تایمر تمرین', style: TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted)),
              trailing: OutlinedButton(
                onPressed: () async {
                  final ok = await NotificationService.instance.requestPermission();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(ok ? 'اعلان محلی فعال شد.' : 'مجوز اعلان داده نشد.')),
                    );
                  }
                },
                child: const Text('بررسی'),
              ),
            ),
          ),
          const SizedBox(height: FlowlinePalette.cardGap),

          // Backup & Restore JSON
          GlassCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('پشتیبان‌گیری و بازیابی', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(
                  provider.lastBackupAt == null
                      ? 'خروجی کامل JSON شامل تمام داده‌ها و تصاویر تمرینی'
                      : 'آخرین بکاپ: ${JalaliHelpers.toFa(provider.daysSinceLastBackup)} روز پیش',
                  style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
                        onPressed: () async {
                          final file = await provider.exportBackup();
                          await Share.shareXFiles([XFile(file.path)], text: 'بکاپ v3 اپلیکیشن مربی علی اسدی');
                        },
                        icon: const Icon(Icons.share_rounded, size: 17),
                        label: const Text('خروجی JSON'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final res = await FilePicker.platform.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: ['json'],
                          );
                          final path = res?.files.single.path;
                          if (path == null) return;
                          final raw = await File(path).readAsString();
                          await provider.importBackup(raw);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('اطلاعات با موفقیت بازیابی شدند.')),
                            );
                          }
                        },
                        icon: const Icon(Icons.restore_rounded, size: 17),
                        label: const Text('بازیابی'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _setupPinDialog(BuildContext context, CoachProvider provider) async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تنظیم رمز ۴ رقمی'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          decoration: const InputDecoration(hintText: 'مثلاً 1234'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          ElevatedButton(
            onPressed: () async {
              final pin = ctrl.text.trim();
              if (pin.length != 4) return;
              await provider.setPin(pin);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('ذخیره رمز'),
          ),
        ],
      ),
    );
  }

  /// #32 Tuition & Renewal Reminder Tracker Sheet
  Future<void> _showTuitionSheet(BuildContext context, CoachProvider provider) async {
    final nameCtrl = TextEditingController();
    final groupCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final dueCtrl = TextEditingController(text: JalaliHelpers.toKey(Jalali.now().addDays(30)));

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Consumer<CoachProvider>(
          builder: (context, prov, _) {
            final todayKey = JalaliHelpers.toKey(Jalali.now());
            return Container(
              height: MediaQuery.of(context).size.height * 0.78,
              decoration: BoxDecoration(
                color: prov.amoledMode ? FlowlinePalette.amoledBlack : FlowlinePalette.sheetSurface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(FlowlinePalette.sheetTopRadius)),
                border: Border.all(color: FlowlinePalette.borderHairline, width: 0.8),
              ),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                children: [
                  const FlowlineSheetHandle(
                    title: 'شهریه و تمدید',
                    subtitle: 'پیگیری پرداخت و تاریخ سررسید هنرجویان',
                  ),
                  Row(
                    children: [
                      Expanded(child: TextField(controller: nameCtrl, decoration: const InputDecoration(hintText: 'نام هنرجو'))),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: groupCtrl, decoration: const InputDecoration(hintText: 'گروه / کلاس'))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: amountCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(hintText: 'مبلغ (تومان)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: TextField(controller: dueCtrl, decoration: const InputDecoration(hintText: 'سررسید YYYY-MM-DD'))),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () async {
                          final name = nameCtrl.text.trim();
                          final amt = int.tryParse(amountCtrl.text.trim()) ?? 0;
                          if (name.isEmpty) return;
                          await prov.addTuitionRecord(
                            memberName: name,
                            groupLabel: groupCtrl.text.trim(),
                            amountToman: amt,
                            paidDateKey: todayKey,
                            dueDateKey: dueCtrl.text.trim().isEmpty ? todayKey : dueCtrl.text.trim(),
                            isPaid: true,
                          );
                          nameCtrl.clear();
                          groupCtrl.clear();
                          amountCtrl.clear();
                        },
                        child: const Text('ثبت'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: prov.tuitionRecords.isEmpty
                        ? const FlowlineEmptyState(
                            icon: Icons.payments_outlined,
                            title: 'هنوز رکورد شهریه‌ای ثبت نشده',
                            subtitle: 'از فرم بالا پرداخت جدید ثبت کنید',
                          )
                        : ListView.separated(
                            itemCount: prov.tuitionRecords.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final t = prov.tuitionRecords[i];
                              final overdue = !t.isPaid || (t.dueDateKey.isNotEmpty && t.dueDateKey.compareTo(todayKey) < 0);
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                                decoration: BoxDecoration(
                                  color: FlowlinePalette.glassFill,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: overdue ? FlowlinePalette.rose.withValues(alpha: 0.3) : FlowlinePalette.borderSoft,
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => prov.toggleTuitionPaid(t.id),
                                      icon: Icon(
                                        t.isPaid ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                        color: t.isPaid ? FlowlinePalette.success : FlowlinePalette.danger,
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(t.memberName, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                                          Text(
                                            '${JalaliHelpers.toFa(t.amountToman.toString())} تومان • سررسید ${JalaliHelpers.toFa(t.dueDateKey)}',
                                            style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textMuted),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (overdue)
                                      const FlowlinePill(label: 'تمدید', color: FlowlinePalette.rose),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.delete_outline_rounded, size: 17, color: FlowlinePalette.textMuted),
                                      onPressed: () => prov.deleteTuitionRecord(t.id),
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

  Future<void> _addSubstyleDialog(BuildContext context, CoachProvider provider, String discId, String discName) async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('سبک جدید برای $discName'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'مثلاً: قدرتی، تعادلی، HIIT')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().isNotEmpty) {
                await provider.addSubstyle(discId, ctrl.text.trim());
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('افزودن'),
          ),
        ],
      ),
    );
  }
}

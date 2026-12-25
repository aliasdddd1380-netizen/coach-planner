import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../services/notification_service.dart';
import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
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
    final accent = FlowlinePalette.accentForMood(provider.currentMood);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 108),
        children: [
          const Text('تنظیمات و دسته‌بندی', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),

          // Disciplines & Sub-styles
          GlassCard(
            glowColor: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('رشته‌ها و سبک‌های تمرینی', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _discCtrl,
                        decoration: const InputDecoration(hintText: 'نام رشته جدید (مثلاً: تی‌آرایکس)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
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
                const SizedBox(height: 12),
                ...provider.disciplines.map((d) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(10),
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
                              Expanded(child: Text(d.name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800))),
                              TextButton(
                                onPressed: () => _addSubstyleDialog(context, provider, d.id, d.name),
                                child: const Text('+ سبک', style: TextStyle(fontSize: 11.5)),
                              ),
                              if (provider.disciplines.length > 1)
                                IconButton(
                                  onPressed: () => provider.deleteDiscipline(d.id),
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: FlowlinePalette.danger),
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
          const SizedBox(height: 12),

          // Notifications Permission Card
          GlassCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: accent.withValues(alpha: 0.16),
                child: Icon(Icons.notifications_active_rounded, color: accent),
              ),
              title: const Text('مجوز اعلان یادآور کلاس‌ها', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              subtitle: const Text('برای نمایش اعلان محلی قبل از شروع هر کلاس', style: TextStyle(fontSize: 11.5, color: FlowlinePalette.textSecondary)),
              trailing: FilledButton.tonal(
                onPressed: () async {
                  final ok = await NotificationService.instance.requestPermission();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(ok ? 'اعلان محلی فعال شد.' : 'مجوز اعلان داده نشد.')),
                    );
                  }
                },
                child: const Text('فعال‌سازی'),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Backup & Restore JSON
          GlassCard(
            glowColor: FlowlinePalette.cyanIce,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('پشتیبان‌گیری و بازیابی (JSON)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text(
                  'خروجی کامل کلاس‌ها، جلسات، دسته‌بندی‌ها و تصاویر تمرینی برای انتقال به گوشی جدید.',
                  style: TextStyle(fontSize: 11.5, color: FlowlinePalette.textSecondary),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () async {
                          final file = await provider.exportBackup();
                          await Share.shareXFiles([XFile(file.path)], text: 'بکاپ اپلیکیشن مربی علی اسدی');
                        },
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: const Text('خروجی بکاپ'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: FlowlinePalette.cyanIce,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: BorderSide(color: FlowlinePalette.cyanIce.withValues(alpha: 0.4)),
                        ),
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
                              const SnackBar(content: Text('اطلاعات و پوسترها با موفقیت بازیابی شدند.')),
                            );
                          }
                        },
                        icon: const Icon(Icons.restore_rounded, size: 18),
                        label: const Text('بازیابی فایل'),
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

  Future<void> _addSubstyleDialog(BuildContext context, CoachProvider provider, String discId, String discName) async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('سبک جدید برای $discName', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'مثلاً: قدرتی، تعادلی، HIIT')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: FlowlinePalette.indigo),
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

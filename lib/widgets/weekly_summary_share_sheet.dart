import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';
import 'glass_card.dart';

/// #31 Shareable Weekly Schedule Summary Image rendered via RepaintBoundary -> PNG
class WeeklySummaryShareSheet extends StatefulWidget {
  final CoachProvider provider;

  const WeeklySummaryShareSheet({super.key, required this.provider});

  static Future<void> show(BuildContext context, CoachProvider provider) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WeeklySummaryShareSheet(provider: provider),
    );
  }

  @override
  State<WeeklySummaryShareSheet> createState() => _WeeklySummaryShareSheetState();
}

class _WeeklySummaryShareSheetState extends State<WeeklySummaryShareSheet> {
  final _boundaryKey = GlobalKey();
  bool _busy = false;

  Future<void> _shareAsImage() async {
    setState(() => _busy = true);
    try {
      final boundary = _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final img = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final pngBytes = byteData.buffer.asUint8List();
      final tmp = await getTemporaryDirectory();
      final file = File(p.join(tmp.path, 'ali_asadi_weekly_summary.png'));
      await file.writeAsBytes(pngBytes);
      await Share.shareXFiles([XFile(file.path)], text: 'برنامه هفتگی مربی علی اسدی');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در ساخت تصویر: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final startOfWeek = provider.selectedDate.addDays(-JalaliHelpers.iranianWeekdayIndex(provider.selectedDate));
    final accent = provider.currentCustomGlowColor;
    final bg = provider.amoledMode ? FlowlinePalette.amoledBlack : FlowlinePalette.sheetSurface;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(FlowlinePalette.sheetTopRadius)),
        border: Border.all(color: FlowlinePalette.borderHairline, width: 0.8),
      ),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FlowlineSheetHandle(
              title: 'تصویر خلاصه برنامه هفته',
              subtitle: 'آماده اشتراک‌گذاری مستقیم در تلگرام، ایتا یا واتس‌اپ',
            ),
            RepaintBoundary(
              key: _boundaryKey,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      accent.withValues(alpha: 0.18),
                      const Color(0xFF0A0E18),
                      const Color(0xFF07090F),
                    ],
                  ),
                  border: Border.all(color: accent.withValues(alpha: 0.28), width: 0.9),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.2),
                          ),
                          child: Icon(Icons.fitness_center_rounded, size: 17, color: accent),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'برنامه هفتگی مربی علی اسدی',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: FlowlinePalette.textPrimary,
                                ),
                              ),
                              Text(
                                'شروع هفته: ${JalaliHelpers.formatFull(startOfWeek)}',
                                style: const TextStyle(fontSize: 11, color: FlowlinePalette.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...List.generate(7, (i) {
                      final d = startOfWeek.addDays(i);
                      final key = JalaliHelpers.toKey(d);
                      final daySessions = provider.sessionsForKey(key);
                      if (daySessions.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.045),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.7),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 76,
                                child: Text(
                                  '${JalaliHelpers.weekdaysShort[i]} ${JalaliHelpers.toFa(d.day)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: accent,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: daySessions.map((s) {
                                    final cls = provider.findClass(s.classId);
                                    if (cls == null) return const SizedBox.shrink();
                                    return Text(
                                      '${cls.name} (${JalaliHelpers.toFa(cls.startTime)})',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: FlowlinePalette.textBody,
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 6),
                    const Text(
                      'COACH: ALI ASADI',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 1.6,
                        color: FlowlinePalette.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _shareAsImage,
                    icon: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.share_rounded, size: 18),
                    label: Text(_busy ? 'در حال ساخت...' : 'اشتراک تصویر PNG'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () {
                    Share.share(provider.buildWeeklyScheduleText());
                  },
                  child: const Text('متن'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

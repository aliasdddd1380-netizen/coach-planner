import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import 'glass_card.dart';

/// #53 Exportable Visual Class Intro / Branding Card ("COACH: ALI ASADI" + 3-day system)
class BrandingCardSheet extends StatefulWidget {
  final CoachProvider provider;

  const BrandingCardSheet({super.key, required this.provider});

  static Future<void> show(BuildContext context, CoachProvider provider) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BrandingCardSheet(provider: provider),
    );
  }

  @override
  State<BrandingCardSheet> createState() => _BrandingCardSheetState();
}

class _BrandingCardSheetState extends State<BrandingCardSheet> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _exportPng() async {
    setState(() => _busy = true);
    try {
      final boundary = _key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final img = await boundary.toImage(pixelRatio: 3.0);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      final tmp = await getTemporaryDirectory();
      final file = File(p.join(tmp.path, 'coach_ali_asadi_card.png'));
      await file.writeAsBytes(data.buffer.asUint8List());
      await Share.shareXFiles([XFile(file.path)], text: 'COACH: ALI ASADI — سیستم تمرین ۳ روز در هفته');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطا در خروجی تصویر: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.provider.currentCustomGlowColor;
    final bg = widget.provider.amoledMode ? FlowlinePalette.amoledBlack : FlowlinePalette.sheetSurface;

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
              title: 'کارت معرفی برند مربی',
              subtitle: 'آماده ارسال در استوری و پیام معرفی کلاس‌ها',
            ),
            RepaintBoundary(
              key: _key,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      accent.withValues(alpha: 0.28),
                      const Color(0xFF0A0D16),
                      const Color(0xFF05070C),
                    ],
                  ),
                  border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accent.withValues(alpha: 0.22),
                            border: Border.all(color: accent.withValues(alpha: 0.45)),
                          ),
                          child: Icon(Icons.fitness_center_rounded, color: accent, size: 22),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'COACH: ALI ASADI',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'مربی بدنسازی و تمرینات عملکردی',
                              style: TextStyle(fontSize: 11.5, color: FlowlinePalette.textSecondary),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'سیستم تمرین ۳ روز در هفته',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: FlowlinePalette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'برنامه‌ریزی گروهی اختصاصی، پایش پیشرفت و تمرینات اصولی با تکیه بر قدرت، هوازی، فانکشنال و موبیلیتی.',
                      style: TextStyle(fontSize: 12, color: FlowlinePalette.textBody, height: 1.6),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FlowlinePill(label: 'روزهای زوج: ش • د • چ', color: accent),
                        const FlowlinePill(label: 'روزهای فرد: ی • س • پ', color: FlowlinePalette.cyanIce),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _busy ? null : _exportPng,
                icon: _busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.share_rounded, size: 18),
                label: Text(_busy ? 'در حال ساخت...' : 'اشتراک‌گذاری کارت PNG'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

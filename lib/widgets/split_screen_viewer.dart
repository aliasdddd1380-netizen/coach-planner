import 'dart:io';

import 'package:flutter/material.dart';

import '../models/workout_poster.dart';
import '../services/wakelock_helper.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';

/// نمای دوتایی (Split-Screen) برای مشاهده هم‌زمان پوسترهای ۲ زیرگروه کلاس (#8)
class SplitScreenViewer extends StatefulWidget {
  final String groupAName;
  final List<WorkoutPoster> groupAPosters;
  final String groupBName;
  final List<WorkoutPoster> groupBPosters;

  const SplitScreenViewer({
    super.key,
    required this.groupAName,
    required this.groupAPosters,
    required this.groupBName,
    required this.groupBPosters,
  });

  @override
  State<SplitScreenViewer> createState() => _SplitScreenViewerState();
}

class _SplitScreenViewerState extends State<SplitScreenViewer> {
  bool _sideBySide = false;

  @override
  void initState() {
    super.initState();
    WakeLockHelper.setEnabled(true);
  }

  @override
  void dispose() {
    WakeLockHelper.setEnabled(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final panes = [
      Expanded(
        child: _SplitPane(
          title: widget.groupAName,
          posters: widget.groupAPosters,
          accent: FlowlinePalette.indigo,
        ),
      ),
      const SizedBox(width: 8, height: 8),
      Expanded(
        child: _SplitPane(
          title: widget.groupBName,
          posters: widget.groupBPosters,
          accent: FlowlinePalette.cyanIce,
        ),
      ),
    ];

    return Scaffold(
      backgroundColor: FlowlinePalette.obsidianDeep,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E1322),
        title: const Text('نمای دوتایی گروه‌ها', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: _sideBySide ? 'نمایش عمودی' : 'نمایش افقی',
            onPressed: () => setState(() => _sideBySide = !_sideBySide),
            icon: Icon(_sideBySide ? Icons.view_agenda_rounded : Icons.view_column_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: _sideBySide ? Row(children: panes) : Column(children: panes),
        ),
      ),
    );
  }
}

class _SplitPane extends StatelessWidget {
  final String title;
  final List<WorkoutPoster> posters;
  final Color accent;

  const _SplitPane({
    required this.title,
    required this.posters,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF111626),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            color: accent.withValues(alpha: 0.16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: accent),
                  ),
                ),
                Text(
                  '${JalaliHelpers.toFa(posters.length)} پوستر',
                  style: const TextStyle(fontSize: 11, color: FlowlinePalette.textSecondary),
                ),
              ],
            ),
          ),
          Expanded(
            child: posters.isEmpty
                ? const Center(
                    child: Text('پوستری برای این گروه ثبت نشده', style: TextStyle(fontSize: 12, color: FlowlinePalette.textMuted)),
                  )
                : PageView.builder(
                    itemCount: posters.length,
                    itemBuilder: (ctx, i) {
                      final p = posters[i];
                      final file = File(p.filePath);
                      return InteractiveViewer(
                        maxScale: 4.0,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (file.existsSync())
                              Image.file(file, fit: BoxFit.contain)
                            else
                              const Center(child: Icon(Icons.broken_image_rounded, color: FlowlinePalette.textMuted)),
                            Positioned(
                              bottom: 6,
                              left: 8,
                              right: 8,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${p.title} (${JalaliHelpers.toFa(i + 1)}/${JalaliHelpers.toFa(posters.length)})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11, color: Colors.white),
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
      ),
    );
  }
}

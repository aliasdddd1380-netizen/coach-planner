import 'dart:io';

import 'package:flutter/material.dart';

import '../models/workout_poster.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';

/// نمایشگر تمام‌صفحه لمسی پوسترها با بزرگنمایی دو انگشتی (InteractiveViewer) و جابه‌جایی (PageView)
class PosterLightbox extends StatefulWidget {
  final List<WorkoutPoster> posters;
  final int initialIndex;
  final String Function(String disciplineId) disciplineName;

  const PosterLightbox({
    super.key,
    required this.posters,
    required this.initialIndex,
    required this.disciplineName,
  });

  @override
  State<PosterLightbox> createState() => _PosterLightboxState();
}

class _PosterLightboxState extends State<PosterLightbox> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.posters[_currentIndex];
    final metaParts = [
      widget.disciplineName(active.disciplineId),
      if (active.substyle.isNotEmpty) active.substyle,
      if (active.targetGroup.isNotEmpty) active.targetGroup,
    ];

    return Scaffold(
      backgroundColor: const Color(0xF503040A),
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: widget.posters.length,
              onPageChanged: (i) => setState(() => _currentIndex = i),
              itemBuilder: (context, index) {
                final poster = widget.posters[index];
                final file = File(poster.filePath);
                return InteractiveViewer(
                  minScale: 0.9,
                  maxScale: 4.5,
                  child: Center(
                    child: file.existsSync()
                        ? Image.file(file, fit: BoxFit.contain)
                        : const Icon(Icons.broken_image_rounded, size: 64, color: FlowlinePalette.textMuted),
                  ),
                );
              },
            ),
            Positioned(
              top: 10,
              left: 14,
              right: 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: FlowlinePalette.borderHairline),
                    ),
                    child: Text(
                      '${JalaliHelpers.toFa(_currentIndex + 1)} / ${JalaliHelpers.toFa(widget.posters.length)}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                  IconButton.filled(
                    onPressed: () => Navigator.of(context).pop(),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.55),
                    ),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Color(0xDD000000), Colors.transparent],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      active.title,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      metaParts.join(' • '),
                      style: const TextStyle(fontSize: 12, color: FlowlinePalette.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

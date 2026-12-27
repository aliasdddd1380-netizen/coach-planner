import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/workout_poster.dart';
import '../services/notification_service.dart';
import '../services/wakelock_helper.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';

enum WorkoutTimerMode { stopwatch, emom, amrap, tabata }

/// Fullscreen poster viewer with pinch-zoom, injury banner (#30), built-in timer, 3-2-1 cues (#36) & ongoing notification (#37)
class PosterLightbox extends StatefulWidget {
  final List<WorkoutPoster> posters;
  final int initialIndex;
  final String Function(String disciplineId) disciplineName;
  final String injuryNote; // #30 optional mobility/injury limitation banner
  final Future<void> Function(WorkoutPoster poster)? onRemoveFromSession;

  const PosterLightbox({
    super.key,
    required this.posters,
    required this.initialIndex,
    required this.disciplineName,
    this.injuryNote = '',
    this.onRemoveFromSession,
  });

  @override
  State<PosterLightbox> createState() => _PosterLightboxState();
}

class _PosterLightboxState extends State<PosterLightbox> {
  late final PageController _pageController;
  late List<WorkoutPoster> _posters;
  late int _currentIndex;

  bool _wakeLock = true;
  bool _showTimer = false;
  bool _miniRestRunning = false;
  int _miniRestSec = 60;
  Timer? _miniRestTimer;
  WorkoutTimerMode _timerMode = WorkoutTimerMode.stopwatch;
  Timer? _ticker;
  bool _running = false;
  int _elapsedSec = 0;
  int _targetMinutes = 10;

  @override
  void initState() {
    super.initState();
    _posters = List<WorkoutPoster>.from(widget.posters);
    _currentIndex = _posters.isEmpty ? 0 : widget.initialIndex.clamp(0, _posters.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
    WakeLockHelper.setEnabled(true);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _miniRestTimer?.cancel();
    NotificationService.instance.cancelTimerNotification();
    _pageController.dispose();
    WakeLockHelper.setEnabled(false);
    super.dispose();
  }

  void _toggleWakeLock() async {
    final next = !_wakeLock;
    setState(() => _wakeLock = next);
    await WakeLockHelper.setEnabled(next);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(next ? 'صفحه روشن می‌ماند.' : 'حالت عادی صفحه فعال شد.'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  String _modeName() {
    switch (_timerMode) {
      case WorkoutTimerMode.stopwatch:
        return 'Stopwatch';
      case WorkoutTimerMode.emom:
        return 'EMOM';
      case WorkoutTimerMode.amrap:
        return 'AMRAP';
      case WorkoutTimerMode.tabata:
        return 'Tabata';
    }
  }

  void _playCue({bool heavy = false}) {
    if (heavy) {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.click);
    } else {
      HapticFeedback.lightImpact();
      SystemSound.play(SystemSoundType.click);
    }
  }

  void _toggleTimerRun() {
    if (_running) {
      _ticker?.cancel();
      NotificationService.instance.cancelTimerNotification();
      setState(() => _running = false);
      return;
    }
    _playCue(heavy: true);
    setState(() => _running = true);
    NotificationService.instance.showOngoingTimerNotification(
      'تایمر تمرین (${_modeName()})',
      _timerLabel(),
    );
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsedSec++;
        if (_timerMode == WorkoutTimerMode.emom) {
          final rem = 60 - (_elapsedSec % 60);
          if (_elapsedSec % 60 == 0) {
            _playCue(heavy: true);
          } else if (rem <= 3 && rem >= 1) {
            _playCue(); // #36 3-2-1 countdown beep/haptic
          }
        } else if (_timerMode == WorkoutTimerMode.tabata) {
          final phase = _elapsedSec % 30;
          final rem = phase < 20 ? 20 - phase : 30 - phase;
          if (phase == 0 || phase == 20) {
            _playCue(heavy: true);
          } else if (rem <= 3 && rem >= 1) {
            _playCue(); // #36 3-2-1 countdown beep/haptic
          }
        } else if (_timerMode == WorkoutTimerMode.amrap) {
          final rem = _targetMinutes * 60 - _elapsedSec;
          if (rem <= 0) {
            _playCue(heavy: true);
            _ticker?.cancel();
            _running = false;
            NotificationService.instance.cancelTimerNotification();
          } else if (rem <= 3) {
            _playCue();
          }
        }
      });
      if (_running && _elapsedSec % 5 == 0) {
        NotificationService.instance.showOngoingTimerNotification(
          'تایمر تمرین (${_modeName()})',
          _timerLabel(),
        );
      }
    });
  }

  void _resetTimer() {
    _ticker?.cancel();
    _miniRestTimer?.cancel();
    NotificationService.instance.cancelTimerNotification();
    setState(() {
      _running = false;
      _elapsedSec = 0;
    });
  }

  String _formatClock(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return JalaliHelpers.toFa('$m:$s');
  }

  String _timerLabel() {
    switch (_timerMode) {
      case WorkoutTimerMode.stopwatch:
        return _formatClock(_elapsedSec);
      case WorkoutTimerMode.emom:
        final round = (_elapsedSec ~/ 60) + 1;
        final rem = 60 - (_elapsedSec % 60);
        return 'راند ${JalaliHelpers.toFa(round)}  •  ${_formatClock(rem == 60 ? 0 : rem)}';
      case WorkoutTimerMode.amrap:
        final rem = (_targetMinutes * 60 - _elapsedSec).clamp(0, _targetMinutes * 60);
        return _formatClock(rem);
      case WorkoutTimerMode.tabata:
        final phase = _elapsedSec % 30;
        final isWork = phase < 20;
        final rem = isWork ? 20 - phase : 30 - phase;
        return '${isWork ? 'کار' : 'استراحت'}  •  ${_formatClock(rem)}';
    }
  }

  Future<void> _confirmAndRemoveCurrent() async {
    final cb = widget.onRemoveFromSession;
    if (cb == null || _posters.isEmpty) return;
    final target = _posters[_currentIndex];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف پوستر از این جلسه'),
        content: Text('آیا «${target.title}» فقط از برنامه همین روز حذف شود؟ (پوستر در دیتابیس باقی می‌ماند)'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: FlowlinePalette.danger, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف از جلسه'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await cb(target);
    if (!mounted) return;
    setState(() {
      _posters.removeAt(_currentIndex);
      if (_currentIndex >= _posters.length && _posters.isNotEmpty) {
        _currentIndex = _posters.length - 1;
      }
    });
    if (_posters.isEmpty) {
      Navigator.of(context).pop();
    } else if (_pageController.hasClients) {
      _pageController.jumpToPage(_currentIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_posters.isEmpty) {
      return const Scaffold(backgroundColor: Color(0xFA03040A));
    }
    final safeIdx = _currentIndex.clamp(0, _posters.length - 1);
    final active = _posters[safeIdx];
    final metaParts = [
      widget.disciplineName(active.disciplineId),
      if (active.substyle.isNotEmpty) active.substyle,
      if (active.difficulty.isNotEmpty) active.difficulty,
    ];

    return Scaffold(
      backgroundColor: const Color(0xFA03040A),
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: _posters.length,
              onPageChanged: (i) => setState(() => _currentIndex = i),
              itemBuilder: (context, index) {
                final poster = _posters[index];
                final file = File(poster.filePath);
                return InteractiveViewer(
                  minScale: 0.9,
                  maxScale: 4.5,
                  child: Center(
                    child: file.existsSync()
                        ? Image.file(file, fit: BoxFit.contain)
                        : const Icon(Icons.broken_image_rounded, size: 56, color: FlowlinePalette.textMuted),
                  ),
                );
              },
            ),
            // Clean minimal top controls
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: FlowlinePalette.borderHairline, width: 0.8),
                        ),
                        child: Text(
                          '${JalaliHelpers.toFa(safeIdx + 1)} / ${JalaliHelpers.toFa(_posters.length)}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: Colors.white),
                        ),
                      ),
                      const Spacer(),
                      IconButton.filled(
                        onPressed: _toggleWakeLock,
                        tooltip: 'روشن ماندن صفحه',
                        style: IconButton.styleFrom(
                          backgroundColor: _wakeLock
                              ? FlowlinePalette.amberGold.withValues(alpha: 0.22)
                              : Colors.black.withValues(alpha: 0.55),
                        ),
                        icon: Icon(
                          _wakeLock ? Icons.wb_sunny_rounded : Icons.bedtime_outlined,
                          color: _wakeLock ? FlowlinePalette.amberGold : Colors.white,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // #57 Quick Music Shortcut
                      IconButton.filled(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('می‌توانید اپلیکیشن موزیک خود را همزمان در پس‌زمینه پخش کنید.')),
                          );
                        },
                        tooltip: 'موزیک تمرین',
                        style: IconButton.styleFrom(backgroundColor: Colors.black.withValues(alpha: 0.55)),
                        icon: const Icon(Icons.music_note_rounded, color: Colors.white, size: 19),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: () => setState(() => _showTimer = !_showTimer),
                        tooltip: 'تایمر تمرین',
                        style: IconButton.styleFrom(
                          backgroundColor: _showTimer
                              ? FlowlinePalette.cyanIce.withValues(alpha: 0.24)
                              : Colors.black.withValues(alpha: 0.55),
                        ),
                        icon: Icon(
                          Icons.timer_outlined,
                          color: _showTimer ? FlowlinePalette.cyanIce : Colors.white,
                          size: 19,
                        ),
                      ),
                      if (widget.onRemoveFromSession != null) ...[
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: _confirmAndRemoveCurrent,
                          tooltip: 'حذف این پوستر از جلسه',
                          style: IconButton.styleFrom(
                            backgroundColor: FlowlinePalette.danger.withValues(alpha: 0.28),
                          ),
                          icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFFD6DC), size: 19),
                        ),
                      ],
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: () => Navigator.of(context).pop(),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black.withValues(alpha: 0.55),
                        ),
                        icon: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                      ),
                    ],
                  ),
                  // #30 Injury / Mobility Limitation Banner
                  if (widget.injuryNote.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: FlowlinePalette.rose.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: FlowlinePalette.rose.withValues(alpha: 0.35), width: 0.8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.healing_outlined, size: 15, color: FlowlinePalette.rose),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'محدودیت حرکتی: ${widget.injuryNote}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFFFD6DC),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Refined Built-in Workout Timer Overlay
            if (_showTimer)
              Positioned(
                bottom: 84,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xEB0D111C),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: FlowlinePalette.borderHairline, width: 0.8),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _ModeBtn(
                              label: 'Stopwatch',
                              active: _timerMode == WorkoutTimerMode.stopwatch,
                              onTap: () {
                                _resetTimer();
                                setState(() => _timerMode = WorkoutTimerMode.stopwatch);
                              },
                            ),
                            _ModeBtn(
                              label: 'EMOM',
                              active: _timerMode == WorkoutTimerMode.emom,
                              onTap: () {
                                _resetTimer();
                                setState(() => _timerMode = WorkoutTimerMode.emom);
                              },
                            ),
                            _ModeBtn(
                              label: 'AMRAP',
                              active: _timerMode == WorkoutTimerMode.amrap,
                              onTap: () {
                                _resetTimer();
                                setState(() => _timerMode = WorkoutTimerMode.amrap);
                              },
                            ),
                            _ModeBtn(
                              label: 'Tabata',
                              active: _timerMode == WorkoutTimerMode.tabata,
                              onTap: () {
                                _resetTimer();
                                setState(() => _timerMode = WorkoutTimerMode.tabata);
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _timerLabel(),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: FlowlinePalette.cyanIce,
                          letterSpacing: 0.5,
                        ),
                      ),
                      if (_timerMode == WorkoutTimerMode.amrap) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              onPressed: _running
                                  ? null
                                  : () => setState(() => _targetMinutes = (_targetMinutes - 1).clamp(1, 60)),
                              icon: const Icon(Icons.remove_circle_outline, size: 20, color: FlowlinePalette.textSecondary),
                            ),
                            Text('${JalaliHelpers.toFa(_targetMinutes)} دقیقه', style: const TextStyle(fontSize: 12.5)),
                            IconButton(
                              onPressed: _running
                                  ? null
                                  : () => setState(() => _targetMinutes = (_targetMinutes + 1).clamp(1, 60)),
                              icon: const Icon(Icons.add_circle_outline, size: 20, color: FlowlinePalette.textSecondary),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _running ? FlowlinePalette.amberGold : FlowlinePalette.indigo,
                              foregroundColor: _running ? Colors.black : Colors.white,
                            ),
                            onPressed: _toggleTimerRun,
                            icon: Icon(_running ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 18),
                            label: Text(_running ? 'توقف' : 'شروع'),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: _resetTimer,
                            icon: const Icon(Icons.refresh_rounded, size: 17),
                            label: const Text('صفر'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            // #45 Floating Rest Mini-Timer Bubble
            Positioned(
              left: 16,
              bottom: _showTimer ? 250 : 88,
              child: GestureDetector(
                onTap: () {
                  if (_miniRestRunning) {
                    _miniRestTimer?.cancel();
                    setState(() {
                      _miniRestRunning = false;
                      _miniRestSec = 60;
                    });
                  } else {
                    _miniRestTimer?.cancel();
                    setState(() {
                      _miniRestRunning = true;
                      _miniRestSec = 60;
                    });
                    _miniRestTimer = Timer.periodic(const Duration(seconds: 1), (_) {
                      if (!mounted) return;
                      setState(() {
                        _miniRestSec--;
                        if (_miniRestSec <= 3 && _miniRestSec >= 1) {
                          _playCue();
                        }
                        if (_miniRestSec <= 0) {
                          _playCue(heavy: true);
                          _miniRestTimer?.cancel();
                          _miniRestRunning = false;
                          _miniRestSec = 60;
                        }
                      });
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _miniRestRunning
                        ? FlowlinePalette.amberGold.withValues(alpha: 0.90)
                        : Colors.black.withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: _miniRestRunning ? Colors.white.withValues(alpha: 0.4) : FlowlinePalette.borderHairline,
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _miniRestRunning ? Icons.stop_rounded : Icons.hourglass_bottom_rounded,
                        size: 14,
                        color: _miniRestRunning ? Colors.black : FlowlinePalette.cyanIce,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _miniRestRunning ? '${JalaliHelpers.toFa(_miniRestSec)} ثانیه' : 'استراحت ۶۰ث',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _miniRestRunning ? Colors.black : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Bottom minimal caption
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Color(0xE0000000), Colors.transparent],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      active.title,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      metaParts.join(' • '),
                      style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textSecondary),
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

class _ModeBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ModeBtn({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: active ? FlowlinePalette.cyanIce.withValues(alpha: 0.18) : Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? FlowlinePalette.cyanIce.withValues(alpha: 0.45) : FlowlinePalette.borderSoft,
              width: 0.8,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: active ? FlowlinePalette.cyanIce : FlowlinePalette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import '../widgets/ambient_backdrop.dart';
import '../widgets/global_search_sheet.dart';
import 'calendar_screen.dart';
import 'classes_screen.dart';
import 'database_screen.dart';
import 'pin_lock_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      context.read<CoachProvider>().lockApp();
    }
  }

  int _index = 0;

  static const _screens = [
    CalendarScreen(),
    ClassesScreen(),
    DatabaseScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CoachProvider>();

    // #38 App PIN Lock Gate
    if (!provider.isLoading && provider.isLocked) {
      return PinLockScreen(
        amoled: provider.amoledMode,
        onVerify: provider.verifyPin,
      );
    }

    final mood = provider.currentMood;
    final accent = provider.currentCustomGlowColor;
    final headerBg = provider.amoledMode
        ? const Color(0xEB0A0C10)
        : const Color(0xCC121826);
    final navBg = provider.amoledMode
        ? const Color(0xF50A0C10)
        : const Color(0xEB181F31);

    return AmbientBackdrop(
      mood: mood,
      customGlow: accent,
      amoled: provider.amoledMode,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            // Sticky Obsidian Glass Header matching the Web/iPad PWA
            ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: headerBg,
                    border: const Border(
                      bottom: BorderSide(color: FlowlinePalette.borderHairline, width: 1.0),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: SizedBox(
                      height: 60,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () => setState(() => _index = 0),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'گروفیت کوچ پلنر',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: FlowlinePalette.textPrimary,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: accent.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: accent.withValues(alpha: 0.35),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      'v3.1',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                        height: 1.2,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            _HeaderIconBtn(
                              icon: Icons.search_rounded,
                              tooltip: 'جستجوی سراسری',
                              onTap: () => GlobalSearchSheet.show(context, provider),
                            ),
                            if (provider.hasPin) ...[
                              const SizedBox(width: 8),
                              _HeaderIconBtn(
                                icon: Icons.lock_outline_rounded,
                                tooltip: 'قفل برنامه',
                                onTap: provider.lockApp,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Active Tab Content (remove top SafeArea padding since Header handles it)
            Expanded(
              child: provider.isLoading
                  ? Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: accent,
                      ),
                    )
                  : MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        child: KeyedSubtree(
                          key: ValueKey(_index),
                          child: _screens[_index],
                        ),
                      ),
                    ),
            ),
          ],
        ),

        // Full-width elevated Bottom Navigation matching Web/iPad PWA
        bottomNavigationBar: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              decoration: BoxDecoration(
                color: navBg,
                border: const Border(
                  top: BorderSide(color: FlowlinePalette.borderHairline, width: 1.0),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: 64,
                  child: Row(
                    children: [
                      _NavItem(
                        icon: Icons.calendar_today_rounded,
                        label: 'تقویم',
                        active: _index == 0,
                        accent: accent,
                        onTap: () => setState(() => _index = 0),
                      ),
                      _NavItem(
                        icon: Icons.fitness_center_rounded,
                        label: 'کلاس‌ها',
                        active: _index == 1,
                        accent: accent,
                        onTap: () => setState(() => _index = 1),
                      ),
                      _NavItem(
                        icon: Icons.grid_view_rounded,
                        label: 'پوسترها',
                        active: _index == 2,
                        accent: accent,
                        onTap: () => setState(() => _index = 2),
                      ),
                      _NavItem(
                        icon: Icons.tune_rounded,
                        label: 'تنظیمات',
                        active: _index == 3,
                        accent: accent,
                        onTap: () => setState(() => _index = 3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderIconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderIconBtn({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 19, color: FlowlinePalette.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              height: 2.5,
              width: active ? 28 : 0,
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: active ? accent : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Icon(
              icon,
              size: 20,
              color: active ? accent : FlowlinePalette.textSecondary,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? FlowlinePalette.textPrimary : FlowlinePalette.textSecondary,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

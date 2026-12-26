import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import '../widgets/ambient_backdrop.dart';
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
    final navBg = provider.amoledMode ? const Color(0xF0000000) : const Color(0xE0121826);

    return AmbientBackdrop(
      mood: mood,
      customGlow: accent,
      amoled: provider.amoledMode,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: provider.isLoading
            ? Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: accent,
                ),
              )
            : AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                child: KeyedSubtree(
                  key: ValueKey(_index),
                  child: _screens[_index],
                ),
              ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  height: 64,
                  decoration: BoxDecoration(
                    color: navBg,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: FlowlinePalette.borderHairline, width: 0.8),
                  ),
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
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: active ? accent : FlowlinePalette.textMuted,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? FlowlinePalette.textPrimary : FlowlinePalette.textMuted,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              height: 2.5,
              width: active ? 18 : 0,
              decoration: BoxDecoration(
                color: active ? accent : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.7),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

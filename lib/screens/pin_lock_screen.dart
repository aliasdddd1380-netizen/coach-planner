import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/flowline_theme.dart';
import '../widgets/ambient_backdrop.dart';
import '../widgets/glass_card.dart';

/// #38 Sleek Flowline obsidian glass 4-digit PIN lock screen
class PinLockScreen extends StatefulWidget {
  final bool amoled;
  final bool Function(String pin) onVerify;

  const PinLockScreen({
    super.key,
    required this.amoled,
    required this.onVerify,
  });

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _pin = '';
  bool _error = false;

  void _tapDigit(String d) {
    if (_pin.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _error = false;
      _pin += d;
    });
    if (_pin.length == 4) {
      final ok = widget.onVerify(_pin);
      if (!ok) {
        HapticFeedback.heavyImpact();
        setState(() {
          _error = true;
          _pin = '';
        });
      }
    }
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _error = false;
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final accent = _error ? FlowlinePalette.danger : FlowlinePalette.indigo;
    return AmbientBackdrop(
      mood: _error ? DayMood.peak : DayMood.coaching,
      customGlow: accent,
      amoled: widget.amoled,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withValues(alpha: 0.12),
                        border: Border.all(color: accent.withValues(alpha: 0.28), width: 0.8),
                      ),
                      child: Icon(Icons.lock_outline_rounded, color: accent, size: 26),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'برنامه‌ریز مربی علی اسدی',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: FlowlinePalette.textPrimary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _error ? 'رمز واردشده نادرست است' : 'رمز ۴ رقمی را وارد کنید',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: _error ? FlowlinePalette.danger : FlowlinePalette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 26),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(4, (i) {
                        final filled = i < _pin.length;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 14,
                          height: 14,
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: filled ? accent : Colors.white.withValues(alpha: 0.08),
                            border: Border.all(
                              color: filled ? accent : Colors.white.withValues(alpha: 0.18),
                              width: 1.0,
                            ),
                            boxShadow: filled
                                ? [
                                    BoxShadow(
                                      color: accent.withValues(alpha: 0.45),
                                      blurRadius: 10,
                                    ),
                                  ]
                                : null,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 32),
                    GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                      borderRadius: 26,
                      child: Column(
                        children: [
                          _buildRow(['۱', '۲', '۳'], ['1', '2', '3']),
                          const SizedBox(height: 12),
                          _buildRow(['۴', '۵', '۶'], ['4', '5', '6']),
                          const SizedBox(height: 12),
                          _buildRow(['۷', '۸', '۹'], ['7', '8', '9']),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              const SizedBox(width: 68, height: 60),
                              _KeyButton(label: '۰', onTap: () => _tapDigit('0')),
                              SizedBox(
                                width: 68,
                                height: 60,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: _backspace,
                                  child: const Center(
                                    child: Icon(
                                      Icons.backspace_outlined,
                                      color: FlowlinePalette.textSecondary,
                                      size: 21,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRow(List<String> fa, List<String> en) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(
        3,
        (i) => _KeyButton(label: fa[i], onTap: () => _tapDigit(en[i])),
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _KeyButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 60,
      child: Material(
        color: Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: FlowlinePalette.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

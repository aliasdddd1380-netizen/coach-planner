import 'package:flutter/material.dart';

import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';
import 'glass_card.dart';

/// #34 Global Quick Search bottom sheet across classes, posters, dates, PRs, tuition & notes
class GlobalSearchSheet extends StatefulWidget {
  final CoachProvider provider;

  const GlobalSearchSheet({super.key, required this.provider});

  static Future<void> show(BuildContext context, CoachProvider provider) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GlobalSearchSheet(provider: provider),
    );
  }

  @override
  State<GlobalSearchSheet> createState() => _GlobalSearchSheetState();
}

class _GlobalSearchSheetState extends State<GlobalSearchSheet> {
  final _ctrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  IconData _iconFor(String cat) {
    switch (cat) {
      case 'class':
        return Icons.fitness_center_rounded;
      case 'poster':
        return Icons.photo_library_outlined;
      case 'session':
        return Icons.event_rounded;
      case 'pr':
        return Icons.emoji_events_outlined;
      case 'tuition':
        return Icons.payments_outlined;
      default:
        return Icons.sticky_note_2_outlined;
    }
  }

  Color _colorFor(String cat) {
    switch (cat) {
      case 'class':
        return FlowlinePalette.indigo;
      case 'poster':
        return FlowlinePalette.cyanIce;
      case 'session':
        return FlowlinePalette.emerald;
      case 'pr':
        return FlowlinePalette.amberGold;
      case 'tuition':
        return FlowlinePalette.rose;
      default:
        return FlowlinePalette.violet;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hits = widget.provider.globalSearch(_query);
    final bg = widget.provider.amoledMode ? FlowlinePalette.amoledBlack : FlowlinePalette.sheetSurface;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.72,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(FlowlinePalette.sheetTopRadius)),
          border: Border.all(color: FlowlinePalette.borderHairline, width: 0.8),
        ),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          children: [
            const FlowlineSheetHandle(
              title: 'جستجوی سراسری',
              subtitle: 'کلاس‌ها، پوسترها، تاریخ‌ها، رکوردها، شهریه و یادداشت‌ها',
            ),
            TextField(
              controller: _ctrl,
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'مثلاً: اسکوات، دی، فاطمی، زانو...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: FlowlinePalette.textMuted),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18, color: FlowlinePalette.textMuted),
                        onPressed: () {
                          _ctrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _query.trim().isEmpty
                  ? const FlowlineEmptyState(
                      icon: Icons.search_rounded,
                      title: 'چی را پیدا کنیم؟',
                      subtitle: 'نام کلاس، پوستر، تاریخ شمسی، رکورد یا نام هنرجو را تایپ کنید',
                    )
                  : hits.isEmpty
                      ? const FlowlineEmptyState(
                          icon: Icons.inbox_outlined,
                          title: 'نتیجه‌ای پیدا نشد',
                          subtitle: 'عبارت دیگری را امتحان کنید',
                        )
                      : ListView.separated(
                          itemCount: hits.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final hit = hits[i];
                            final color = _colorFor(hit.category);
                            return InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                if (hit.dateKey != null) {
                                  widget.provider.selectDate(JalaliHelpers.parseKey(hit.dateKey!));
                                }
                                Navigator.pop(context);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: FlowlinePalette.glassFill,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: FlowlinePalette.borderSoft, width: 0.8),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(11),
                                        color: color.withValues(alpha: 0.12),
                                      ),
                                      child: Icon(_iconFor(hit.category), size: 18, color: color),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            hit.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: FlowlinePalette.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            hit.subtitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: FlowlinePalette.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (hit.dateKey != null)
                                      const Icon(Icons.arrow_back_ios_new_rounded, size: 12, color: FlowlinePalette.textMuted),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

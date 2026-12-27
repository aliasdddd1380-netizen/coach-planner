import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';
import '../widgets/attach_poster_sheet.dart';
import '../widgets/glass_card.dart';
import '../widgets/poster_lightbox.dart';

class DatabaseScreen extends StatelessWidget {
  const DatabaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CoachProvider>();
    final accent = provider.currentCustomGlowColor;
    final filtered = provider.filteredPosters;

    final discMatches = provider.disciplines.where((d) => d.id == provider.filterDisciplineId);
    final selectedDisc = discMatches.isNotEmpty ? discMatches.first : null;
    final substyles = selectedDisc != null
        ? selectedDisc.substyles
        : provider.disciplines.expand((d) => d.substyles).toSet().toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          FlowlinePalette.screenPadH,
          12,
          FlowlinePalette.screenPadH,
          28,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'پوسترها',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: FlowlinePalette.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      '${JalaliHelpers.toFa(provider.activePostersCount)} فعال  •  ${JalaliHelpers.toFa(provider.archivedPostersCount)} آرشیو',
                      style: const TextStyle(fontSize: 12, color: FlowlinePalette.textMuted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'آرشیو خودکار (>۹۰ روز)',
                onPressed: () async {
                  final n = await provider.autoArchiveOldPosters();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(n > 0 ? '${JalaliHelpers.toFa(n)} پوستر قدیمی آرشیو شد.' : 'پوستر استفاده‌نشده بالای ۹۰ روز یافت نشد.'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.inventory_2_outlined, size: 20, color: FlowlinePalette.textSecondary),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.white),
                onPressed: () async {
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 1600,
                    maxHeight: 2000,
                    imageQuality: 80,
                  );
                  if (picked == null || !context.mounted) return;
                  await showPosterMetadataDialog(context, sourcePath: picked.path);
                },
                icon: const Icon(Icons.upload_rounded, size: 17),
                label: const Text('آپلود'),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // #35 Active / Archive segmented toggle
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text('فعال (${JalaliHelpers.toFa(provider.activePostersCount)})')),
                ButtonSegment(value: true, label: Text('آرشیو (${JalaliHelpers.toFa(provider.archivedPostersCount)})')),
              ],
              selected: {provider.showArchivedPosters},
              onSelectionChanged: (s) => provider.setShowArchivedPosters(s.first),
            ),
          ),
          const SizedBox(height: 14),

          // Search & clean minimal filter bar
          GlassCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded, size: 19, color: FlowlinePalette.textMuted),
                    hintText: 'جستجو در عنوان، سبک یا تگ...',
                    isDense: true,
                  ),
                  onChanged: (v) => provider.setDbFilters(search: v),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 32,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FilterPill(
                        label: 'همه رشته‌ها',
                        active: provider.filterDisciplineId == 'all',
                        accent: accent,
                        onTap: () => provider.setDbFilters(disciplineId: 'all'),
                      ),
                      ...provider.disciplines.map((d) => _FilterPill(
                            label: d.name,
                            active: provider.filterDisciplineId == d.id,
                            accent: accent,
                            onTap: () => provider.setDbFilters(disciplineId: d.id),
                          )),
                    ],
                  ),
                ),
                if (substyles.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 30,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _FilterPill(
                          label: 'همه سبک‌ها',
                          active: provider.filterSubstyle == 'all',
                          accent: FlowlinePalette.cyanIce,
                          onTap: () => provider.setDbFilters(substyle: 'all'),
                        ),
                        ...substyles.map((s) => _FilterPill(
                              label: s,
                              active: provider.filterSubstyle == s,
                              accent: FlowlinePalette.cyanIce,
                              onTap: () => provider.setDbFilters(substyle: s),
                            )),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Training Packs strip
          if (!provider.showArchivedPosters) ...[
            Row(
              children: [
                const Expanded(
                  child: Text('پکیج‌های تمرینی', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                ),
                TextButton.icon(
                  onPressed: provider.posters.isEmpty ? null : () => _createPackDialog(context, provider),
                  icon: const Icon(Icons.add_box_outlined, size: 16),
                  label: const Text('پکیج جدید', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            if (provider.trainingPacks.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: provider.trainingPacks
                      .map((pack) => InputChip(
                            label: Text('${pack.name} (${JalaliHelpers.toFa(pack.posterIds.length)})', style: const TextStyle(fontSize: 11.5)),
                            onDeleted: () => provider.deleteTrainingPack(pack.id),
                          ))
                      .toList(),
                ),
              ),
          ],

          if (filtered.isEmpty)
            GlassCard(
              child: FlowlineEmptyState(
                icon: provider.showArchivedPosters ? Icons.archive_outlined : Icons.photo_library_outlined,
                title: provider.showArchivedPosters ? 'آرشیو خالی است' : 'پوستری پیدا نشد',
                subtitle: provider.showArchivedPosters
                    ? 'پوسترهای قدیمی (>۹۰ روز) اینجا نگه‌داری می‌شوند'
                    : 'پوستر جدید آپلود کنید یا فیلترها را تغییر دهید',
                accent: accent,
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemCount: filtered.length,
              itemBuilder: (ctx, i) {
                final p = filtered[i];
                final file = File(p.filePath);
                return GlassCard(
                  padding: EdgeInsets.zero,
                  borderRadius: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PosterLightbox(
                                posters: filtered,
                                initialIndex: i,
                                disciplineName: provider.disciplineName,
                              ),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                            child: file.existsSync()
                                ? Image.file(file, fit: BoxFit.cover)
                                : const Center(child: Icon(Icons.broken_image_rounded, color: FlowlinePalette.textMuted)),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    '${provider.disciplineName(p.disciplineId)} • ${JalaliHelpers.toFa(p.usageCount)}×',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 10.5, color: FlowlinePalette.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.more_vert_rounded, size: 18, color: FlowlinePalette.textSecondary),
                              color: FlowlinePalette.obsidianSurface,
                              onSelected: (v) async {
                                if (v == 'replace') {
                                  await _replacePosterFlow(context, provider, p.id);
                                } else if (v == 'archive') {
                                  await provider.archivePoster(p.id, !p.isArchived);
                                } else if (v == 'delete') {
                                  final detached = await provider.deletePoster(p);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                                    // #39 Undo SnackBar on poster delete (restores session attachments too)
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('«${p.title}» حذف شد.'),
                                        action: SnackBarAction(
                                          label: 'بازگشت',
                                          textColor: FlowlinePalette.cyanIce,
                                          onPressed: () => provider.restorePosterObject(p, attachments: detached),
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(value: 'replace', child: Text('تعویض تصویر')),
                                PopupMenuItem(
                                  value: 'archive',
                                  child: Text(p.isArchived ? 'بازگردانی از آرشیو' : 'انتقال به آرشیو'),
                                ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text('حذف', style: TextStyle(color: FlowlinePalette.danger)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Future<void> _replacePosterFlow(BuildContext context, CoachProvider provider, String posterId) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 2000,
      imageQuality: 80,
    );
    if (picked == null || !context.mounted) return;
    await provider.replacePosterImage(posterId, picked.path);
  }

  Future<void> _createPackDialog(BuildContext context, CoachProvider provider) async {
    final nameCtrl = TextEditingController();
    final picked = <String>{};
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('ساخت پکیج تمرینی'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'نام پکیج')),
                  const SizedBox(height: 10),
                  ...provider.posters.where((p) => !p.isArchived).map((p) => CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: picked.contains(p.id),
                        title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            picked.add(p.id);
                          } else {
                            picked.remove(p.id);
                          }
                        }),
                      )),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
            ElevatedButton(
              onPressed: picked.isEmpty
                  ? null
                  : () async {
                      final name = nameCtrl.text.trim().isEmpty ? 'پکیج تمرینی' : nameCtrl.text.trim();
                      await provider.saveTrainingPack(name: name, posterIds: picked.toList());
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.active,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: BoxDecoration(
            color: active ? accent.withValues(alpha: 0.18) : Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? accent.withValues(alpha: 0.45) : FlowlinePalette.borderSoft,
              width: 0.8,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? FlowlinePalette.textPrimary : FlowlinePalette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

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
    final accent = FlowlinePalette.accentForMood(provider.currentMood);
    final filtered = provider.filteredPosters;

    final discMatches = provider.disciplines.where((d) => d.id == provider.filterDisciplineId);
    final selectedDisc = discMatches.isNotEmpty ? discMatches.first : null;
    final substyles = selectedDisc != null
        ? selectedDisc.substyles
        : provider.disciplines.expand((d) => d.substyles).toSet().toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 108),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('دیتابیس پوسترها', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    Text(
                      '${JalaliHelpers.toFa(provider.posters.length)} تصویر ذخیره‌شده دائمی (sqflite)',
                      style: const TextStyle(fontSize: 11.5, color: FlowlinePalette.textSecondary),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 88);
                  if (picked == null || !context.mounted) return;
                  await showPosterMetadataDialog(context, sourcePath: picked.path);
                },
                icon: const Icon(Icons.upload_rounded, size: 18),
                label: const Text('آپلود', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 12),

          GlassCard(
            glowColor: accent,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                    hintText: 'جستجو در عنوان، گروه هدف یا تگ...',
                  ),
                  onChanged: (v) => provider.setDbFilters(search: v),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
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
                const SizedBox(height: 8),
                SizedBox(
                  height: 34,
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
            ),
          ),
          const SizedBox(height: 12),

          if (filtered.isEmpty)
            GlassCard(
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Column(
                  children: [
                    Icon(Icons.photo_library_outlined, size: 42, color: FlowlinePalette.textMuted),
                    SizedBox(height: 10),
                    Text(
                      'پوستری با این مشخصات یافت نشد.',
                      style: TextStyle(color: FlowlinePalette.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.68,
              ),
              itemCount: filtered.length,
              itemBuilder: (ctx, i) {
                final p = filtered[i];
                final file = File(p.filePath);
                return GlassCard(
                  padding: EdgeInsets.zero,
                  borderRadius: 16,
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
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                            child: file.existsSync()
                                ? Image.file(file, fit: BoxFit.cover)
                                : const Center(child: Icon(Icons.broken_image_rounded, color: FlowlinePalette.textMuted)),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 3),
                            Text(
                              '${provider.disciplineName(p.disciplineId)}${p.substyle.isNotEmpty ? ' • ${p.substyle}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 10.5, color: accent),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(0, 30),
                                      side: const BorderSide(color: FlowlinePalette.borderHairline),
                                    ),
                                    onPressed: () async {
                                      final picker = ImagePicker();
                                      final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 88);
                                      if (picked != null) {
                                        await provider.replacePosterImage(p.id, picked.path);
                                      }
                                    },
                                    child: const Text('تعویض', style: TextStyle(fontSize: 11)),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  style: IconButton.styleFrom(
                                    backgroundColor: FlowlinePalette.danger.withValues(alpha: 0.14),
                                    minimumSize: const Size(30, 30),
                                    padding: EdgeInsets.zero,
                                  ),
                                  onPressed: () => provider.deletePoster(p),
                                  icon: const Icon(Icons.delete_outline_rounded, size: 16, color: FlowlinePalette.danger),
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
      child: ChoiceChip(
        label: Text(label, style: TextStyle(fontSize: 11.5, color: active ? Colors.white : FlowlinePalette.textSecondary)),
        selected: active,
        selectedColor: accent.withValues(alpha: 0.35),
        backgroundColor: Colors.white.withValues(alpha: 0.05),
        side: BorderSide(color: active ? accent : FlowlinePalette.borderHairline),
        onSelected: (_) => onTap(),
      ),
    );
  }
}

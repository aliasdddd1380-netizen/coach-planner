import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../state/coach_provider.dart';
import '../theme/flowline_theme.dart';
import '../utils/jalali_helpers.dart';

const List<String> kAgeGroups = ['همه سنین', '۲۰ تا ۴۵ سال', '۴۰ تا ۶۰ سال', 'جوانان', 'سالمندان'];
const List<String> kDifficulties = ['مبتدی', 'متوسط', 'پیشرفته'];

Future<void> showAttachPosterSheet(
  BuildContext context, {
  required String sessionId,
  required String groupId,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF121728),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) {
      final provider = context.read<CoachProvider>();
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'افزودن پوستر تمرینی به این گروه',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: FlowlinePalette.indigo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.upload_rounded),
                label: const Text('آپلود تصویر جدید (فشرده‌سازی خودکار)'),
                onPressed: () async {
                  Navigator.pop(sheetCtx);
                  final picker = ImagePicker();
                  // #20 Smart image compression via image_picker built-in resizing
                  final picked = await picker.pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 1600,
                    maxHeight: 2000,
                    imageQuality: 80,
                  );
                  if (picked == null || !context.mounted) return;
                  await showPosterMetadataDialog(
                    context,
                    sourcePath: picked.path,
                    attachSessionId: sessionId,
                    attachGroupId: groupId,
                  );
                },
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: FlowlinePalette.cyanIce,
                  side: BorderSide(color: FlowlinePalette.cyanIce.withValues(alpha: 0.4)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.collections_rounded),
                label: Text('انتخاب از دیتابیس پوسترها (${JalaliHelpers.toFa(provider.posters.length)})'),
                onPressed: () {
                  Navigator.pop(sheetCtx);
                  _showPickFromDbSheet(context, sessionId: sessionId, groupId: groupId);
                },
              ),
              if (provider.trainingPacks.isNotEmpty) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: FlowlinePalette.amberGold,
                    side: BorderSide(color: FlowlinePalette.amberGold.withValues(alpha: 0.4)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(Icons.inventory_2_rounded),
                  label: Text('افزودن پکیج تمرینی آماده (${JalaliHelpers.toFa(provider.trainingPacks.length)})'),
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    _showPickTrainingPackSheet(context, sessionId: sessionId, groupId: groupId);
                  },
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

Future<void> showPosterMetadataDialog(
  BuildContext context, {
  required String sourcePath,
  String? attachSessionId,
  String? attachGroupId,
}) async {
  final provider = context.read<CoachProvider>();
  final titleCtrl = TextEditingController();
  final targetCtrl = TextEditingController();
  final tagsCtrl = TextEditingController();
  String selectedDiscId = provider.disciplines.isNotEmpty ? provider.disciplines.first.id : '';
  String selectedSub = provider.disciplines.isNotEmpty && provider.disciplines.first.substyles.isNotEmpty
      ? provider.disciplines.first.substyles.first
      : '';
  String selectedAge = kAgeGroups.first;
  String selectedDiff = kDifficulties[1];

  await showDialog<void>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          final discMatches = provider.disciplines.where((d) => d.id == selectedDiscId);
          final disc = discMatches.isNotEmpty ? discMatches.first : null;
          final subs = disc?.substyles ?? const <String>[];
          return AlertDialog(
            title: const Text('مشخصات پوستر تمرینی', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'عنوان پوستر *', hintText: 'مثلاً: تمرین فول‌بادی جلسه ۱'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedDiscId.isEmpty ? null : selectedDiscId,
                    decoration: const InputDecoration(labelText: 'رشته ورزشی'),
                    items: provider.disciplines
                        .map((d) => DropdownMenuItem(value: d.id, child: Text(d.name)))
                        .toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      final ndMatches = provider.disciplines.where((d) => d.id == v);
                      if (ndMatches.isEmpty) return;
                      final nd = ndMatches.first;
                      setState(() {
                        selectedDiscId = v;
                        selectedSub = nd.substyles.isNotEmpty ? nd.substyles.first : '';
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    key: ValueKey(selectedDiscId),
                    initialValue: subs.contains(selectedSub) ? selectedSub : (subs.isNotEmpty ? subs.first : null),
                    decoration: const InputDecoration(labelText: 'سبک تمرینی'),
                    items: subs.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                    onChanged: (v) => setState(() => selectedSub = v ?? ''),
                  ),
                  const SizedBox(height: 10),
                  // #11 Age Group & Difficulty tags
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedAge,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'رده سنی'),
                          items: kAgeGroups.map((a) => DropdownMenuItem(value: a, child: Text(a, overflow: TextOverflow.ellipsis))).toList(),
                          onChanged: (v) => setState(() => selectedAge = v ?? kAgeGroups.first),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedDiff,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'سطح'),
                          items: kDifficulties.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                          onChanged: (v) => setState(() => selectedDiff = v ?? kDifficulties[1]),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: targetCtrl,
                    decoration: const InputDecoration(labelText: 'یادداشت گروه هدف (اختیاری)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: tagsCtrl,
                    decoration: const InputDecoration(labelText: 'تگ‌های اضافی (اختیاری)', hintText: 'دمبل، بدون تجهیزات'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: FlowlinePalette.indigo),
                onPressed: () async {
                  final title = titleCtrl.text.trim().isEmpty ? 'پوستر تمرینی' : titleCtrl.text.trim();
                  final created = await provider.addPosterFromPath(
                    sourcePath: sourcePath,
                    title: title,
                    disciplineId: selectedDiscId,
                    substyle: selectedSub,
                    targetGroup: targetCtrl.text.trim(),
                    ageGroup: selectedAge,
                    difficulty: selectedDiff,
                    tags: tagsCtrl.text.trim(),
                  );
                  if (attachSessionId != null && attachGroupId != null) {
                    await provider.attachPostersToGroup(
                      sessionId: attachSessionId,
                      groupId: attachGroupId,
                      posterIds: [created.id],
                    );
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('ذخیره'),
              ),
            ],
          );
        },
      );
    },
  );
}

void _showPickTrainingPackSheet(
  BuildContext context, {
  required String sessionId,
  required String groupId,
}) {
  final provider = context.read<CoachProvider>();
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF121728),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          const Text('انتخاب پکیج تمرینی آماده', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ...provider.trainingPacks.map((pack) => ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x2AF59E0B),
                  child: Icon(Icons.inventory_2_rounded, color: FlowlinePalette.amberGold, size: 20),
                ),
                title: Text(pack.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${JalaliHelpers.toFa(pack.posterIds.length)} پوستر'),
                onTap: () async {
                  await provider.attachPostersToGroup(
                    sessionId: sessionId,
                    groupId: groupId,
                    posterIds: pack.posterIds,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              )),
        ],
      ),
    ),
  );
}

void _showPickFromDbSheet(
  BuildContext context, {
  required String sessionId,
  required String groupId,
}) {
  final provider = context.read<CoachProvider>();
  final selectedIds = <String>{};

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF121728),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return DraggableScrollableSheet(
            initialChildSize: 0.72,
            minChildSize: 0.45,
            maxChildSize: 0.92,
            expand: false,
            builder: (ctx, scrollCtrl) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('انتخاب از دیتابیس', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: FlowlinePalette.indigo),
                          onPressed: selectedIds.isEmpty
                              ? null
                              : () async {
                                  await provider.attachPostersToGroup(
                                    sessionId: sessionId,
                                    groupId: groupId,
                                    posterIds: selectedIds.toList(),
                                  );
                                  if (ctx.mounted) Navigator.pop(ctx);
                                },
                          child: Text('افزودن (${JalaliHelpers.toFa(selectedIds.length)})'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: provider.posters.isEmpty
                          ? const Center(
                              child: Text('دیتابیس پوسترها فعلاً خالی است.', style: TextStyle(color: FlowlinePalette.textSecondary)),
                            )
                          : GridView.builder(
                              controller: scrollCtrl,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio: 0.78,
                              ),
                              itemCount: provider.posters.length,
                              itemBuilder: (ctx, i) {
                                final p = provider.posters[i];
                                final isPicked = selectedIds.contains(p.id);
                                final f = File(p.filePath);
                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      if (isPicked) {
                                        selectedIds.remove(p.id);
                                      } else {
                                        selectedIds.add(p.id);
                                      }
                                    });
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isPicked ? FlowlinePalette.cyanIce : FlowlinePalette.borderHairline,
                                        width: isPicked ? 2 : 1,
                                      ),
                                      color: const Color(0xFF0D111D),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        if (f.existsSync())
                                          Image.file(f, fit: BoxFit.cover)
                                        else
                                          const Icon(Icons.image_not_supported_rounded, color: FlowlinePalette.textMuted),
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: CircleAvatar(
                                            radius: 12,
                                            backgroundColor: isPicked ? FlowlinePalette.cyanIce : Colors.black54,
                                            child: isPicked ? const Icon(Icons.check, size: 15, color: Colors.black) : null,
                                          ),
                                        ),
                                        Positioned(
                                          bottom: 0,
                                          left: 0,
                                          right: 0,
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            color: Colors.black.withValues(alpha: 0.65),
                                            child: Text(
                                              p.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
    },
  );
}

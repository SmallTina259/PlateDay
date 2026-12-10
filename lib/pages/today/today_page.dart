import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/meal_entry.dart';
import '../../providers/meal_providers.dart';
import '../../theme/plateday_theme.dart';
import '../../utils/chinese_date_format.dart';
import '../../widgets/plate_common_widgets.dart';
import 'today_plate_card.dart';

/// 今日餐盘首页（Tab 1）。
class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  void _openStudio(BuildContext context) {
    context.push('/studio');
  }

  void _openDetail(BuildContext context, WidgetRef ref, MealEntry entry) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MealDetailSheet(
        entry: entry,
        onDelete: () => ref.read(mealActionsProvider).deleteMeal(entry),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mealsAsync = ref.watch(todayMealsProvider);
    final now = DateTime.now();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: mealsAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: PlateColors.clay,
                  ),
                ),
                error: (e, _) => Center(
                  child: Text('读取记录失败：$e', style: PlateText.body),
                ),
                data: (entries) => ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  children: [
                    const PlateKicker(),
                    const SizedBox(height: 8),
                    Text(formatChineseFullDate(now), style: PlateText.display),
                    const SizedBox(height: 10),
                    Text(
                      entries.isEmpty
                          ? '今天还没有记录，拍下眼前这一餐，慢慢填满纸面。'
                          : '今天已收集 ${entries.length} 张食物贴纸，轻点贴纸可回看原图与备注。',
                      style: PlateText.voice,
                    ),
                    const SizedBox(height: 24),
                    TodayPlateCard(
                      entries: entries,
                      onTapEntry: (e) => _openDetail(context, ref, e),
                      onTapEmpty: () => _openStudio(context),
                    ),
                    if (entries.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      const Text('今日记录', style: PlateText.meta),
                      const SizedBox(height: 8),
                      for (var i = 0; i < entries.length; i++) ...[
                        _MealStreamRow(
                          entry: entries[i],
                          onTap: () => _openDetail(context, ref, entries[i]),
                        ),
                        if (i < entries.length - 1)
                          const Divider(height: 1, color: PlateColors.hairline),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            // 底部唯一墨黑实心主按钮，带实底防内容透出
            Container(
              color: PlateColors.canvas,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: PlateColors.cta,
                    foregroundColor: PlateColors.ctaInk,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  onPressed: () => _openStudio(context),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: const Text(
                    '拍一张 · 制作贴纸',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MealStreamRow extends StatelessWidget {
  const _MealStreamRow({required this.entry, required this.onTap});

  final MealEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: PlateColors.surfaceSunk,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: PlateColors.hairline, width: 0.5),
              ),
              child: Image.file(
                File(entry.stickerWebpPath),
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(entry.title, style: PlateText.rowTitle),
                      const SizedBox(width: 8),
                      Text(entry.mealType.label, style: PlateText.meta),
                    ],
                  ),
                  if (entry.note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      entry.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: PlateText.voice.copyWith(
                        fontSize: 14,
                        color: PlateColors.secondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(formatTimeHHmm(entry.createdAt), style: PlateText.meta),
          ],
        ),
      ),
    );
  }
}

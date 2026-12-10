import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/meal_entry.dart';
import '../../providers/meal_providers.dart';
import '../../theme/plateday_theme.dart';
import '../../utils/chinese_date_format.dart';
import '../../widgets/plate_common_widgets.dart';
import 'monthly_bar_chart.dart';

/// 贴纸册与月度统计页（Tab 2）。
class AlbumPage extends ConsumerWidget {
  const AlbumPage({super.key});

  List<int> _buildLast14DaysCounts(List<MealEntry> entries) {
    final now = DateTime.now();
    final map = <String, int>{};
    for (final e in entries) {
      map[e.dateKey] = (map[e.dateKey] ?? 0) + 1;
    }
    return List<int>.generate(14, (idx) {
      final day = now.subtract(Duration(days: 13 - idx));
      return map[formatDateKey(day)] ?? 0;
    });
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
    final monthAsync = ref.watch(currentMonthMealsProvider);
    final monthLabel = formatChineseMonth(DateTime.now());

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: monthAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: PlateColors.clay,
            ),
          ),
          error: (e, _) => Center(
            child: Text('读取贴纸册失败：$e', style: PlateText.body),
          ),
          data: (entries) {
            final counts = _buildLast14DaysCounts(entries);
            final activeDays = entries.map((e) => e.dateKey).toSet().length;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              children: [
                const PlateKicker(label: 'PlateDay · 贴纸册'),
                const SizedBox(height: 8),
                Text(
                  '$monthLabel，你收集了 ${entries.length} 张食物贴纸',
                  style: PlateText.display,
                ),
                const SizedBox(height: 22),
                PlateCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('近 14 日记录节律', style: PlateText.meta),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${entries.length}',
                            style: PlateText.figure.copyWith(
                              color: PlateColors.clay,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '张 · 覆盖 $activeDays 天',
                            style: PlateText.meta,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      RecentDaysBarChart(counts: counts),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const Text('本月贴纸墙', style: PlateText.meta),
                const SizedBox(height: 14),
                if (entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: Center(
                      child: Text(
                        '本月还没有食物贴纸，去「今日」拍下第一餐吧。',
                        style: PlateText.voice,
                      ),
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: entries.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.88,
                        ),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return GestureDetector(
                        onTap: () => _openDetail(context, ref, entry),
                        child: Column(
                          children: [
                            Expanded(
                              child: Transform.rotate(
                                angle: entry.rotationDeg * math.pi / 180.0,
                                child: Image.file(
                                  File(entry.stickerWebpPath),
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              entry.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PlateText.meta.copyWith(
                                color: PlateColors.ink,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/plateday_theme.dart';

/// 极简 14 日柱图（遵循 DESIGN.md：无坐标轴、历史柱 #E6E3DA、今日柱 #D97757、仅标峰值）。
class RecentDaysBarChart extends StatelessWidget {
  const RecentDaysBarChart({super.key, required this.counts});

  /// 长度为 14 的每日贴纸数，最后一个元素代表今日。
  final List<int> counts;

  @override
  Widget build(BuildContext context) {
    final maxVal = counts.fold<int>(0, math.max);
    final peakIndex = maxVal > 0 ? counts.lastIndexOf(maxVal) : -1;

    return SizedBox(
      height: 76,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < counts.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.5),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (i == peakIndex)
                      Text(
                        '${counts[i]}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: PlateColors.secondary,
                          fontWeight: FontWeight.w500,
                        ),
                      )
                    else
                      const SizedBox(height: 15),
                    const SizedBox(height: 4),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      height: maxVal == 0
                          ? 4
                          : math.max(4, (counts[i] / maxVal) * 52),
                      decoration: BoxDecoration(
                        color: i == counts.length - 1
                            ? PlateColors.clay
                            : PlateColors.hairline,
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

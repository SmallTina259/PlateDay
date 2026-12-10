import 'dart:io';
import 'dart:math' as math;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/meal_entry.dart';
import '../../theme/plateday_theme.dart';
import '../../widgets/plate_common_widgets.dart';

/// 今日餐盘贴纸卡：把今日食物贴纸带自然倾角与极轻暖影摆放在白色 r18 纸面上。
class TodayPlateCard extends StatelessWidget {
  const TodayPlateCard({
    super.key,
    required this.entries,
    required this.onTapEntry,
    required this.onTapEmpty,
  });

  final List<MealEntry> entries;
  final ValueChanged<MealEntry> onTapEntry;
  final VoidCallback onTapEmpty;

  @override
  Widget build(BuildContext context) {
    return PlateCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('今日餐盘', style: PlateText.meta),
              const Spacer(),
              Text(
                '${entries.length} 张贴纸',
                style: PlateText.meta.copyWith(
                  color: entries.isEmpty
                      ? PlateColors.tertiary
                      : PlateColors.clay,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (entries.isEmpty)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTapEmpty,
              child: const SizedBox(
                width: double.infinity,
                height: 160,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.camera,
                      size: 28,
                      color: PlateColors.tertiary,
                    ),
                    SizedBox(height: 10),
                    Text('餐盘还空着，贴上今天第一餐吧', style: PlateText.voice),
                    SizedBox(height: 4),
                    Text('拍照或从相册选图，自动抠成食物贴纸', style: PlateText.meta),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 14,
                runSpacing: 14,
                alignment: WrapAlignment.center,
                children: entries.map((entry) {
                  return GestureDetector(
                    onTap: () => onTapEntry(entry),
                    child: Transform.rotate(
                      angle: entry.rotationDeg * math.pi / 180.0,
                      child: Container(
                        width: entries.length == 1 ? 168 : 112,
                        height: entries.length == 1 ? 168 : 112,
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: PlateColors.ink.withValues(alpha: 0.11),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Image.file(
                          File(entry.stickerWebpPath),
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

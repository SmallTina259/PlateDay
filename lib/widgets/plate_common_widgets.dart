import 'dart:io';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/meal_entry.dart';
import '../theme/plateday_theme.dart';
import '../utils/chinese_date_format.dart';

/// 极简页眉 kicker：1 处陶土橘小符号 + 13sp 三级灰标识。
class PlateKicker extends StatelessWidget {
  const PlateKicker({super.key, this.label = 'PlateDay'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(LucideIcons.utensils, size: 14, color: PlateColors.clay),
        const SizedBox(width: 6),
        Text(label, style: PlateText.meta),
      ],
    );
  }
}

/// 白色 r18 + 1dp 发丝线容器（无重阴影）。
class PlateCard extends StatelessWidget {
  const PlateCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: PlateColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PlateColors.hairline),
      ),
      child: child,
    );
  }
}

/// 下沉胶囊按钮（选中态用 #F0EEE6 暖灰底 + 墨色字，不用黑底）。
class PlateChip extends StatelessWidget {
  const PlateChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.selected = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? PlateColors.surfaceSunk : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? PlateColors.surfaceSunk : PlateColors.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: selected ? PlateColors.ink : PlateColors.tertiary,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected ? PlateColors.ink : PlateColors.tertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 贴纸点击后的手账详情弹窗（可切换查看贴纸 / 原图，支持删除）。
class MealDetailSheet extends StatefulWidget {
  const MealDetailSheet({
    super.key,
    required this.entry,
    required this.onDelete,
  });

  final MealEntry entry;
  final Future<void> Function() onDelete;

  @override
  State<MealDetailSheet> createState() => _MealDetailSheetState();
}

class _MealDetailSheetState extends State<MealDetailSheet> {
  bool _showOriginal = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final imgPath =
        _showOriginal ? entry.originalWebpPath : entry.stickerWebpPath;
    return Container(
      decoration: const BoxDecoration(
        color: PlateColors.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: PlateColors.hairline,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                PlateChip(
                  label: entry.mealType.label,
                  selected: true,
                  onTap: null,
                ),
                const SizedBox(width: 8),
                Text(
                  '${formatShortMonthDay(entry.createdAt)} ${formatTimeHHmm(entry.createdAt)}',
                  style: PlateText.meta,
                ),
                const Spacer(),
                PlateChip(
                  label: _showOriginal ? '看贴纸' : '看原图',
                  onTap: () => setState(() => _showOriginal = !_showOriginal),
                ),
              ],
            ),
            const SizedBox(height: 16),
            PlateCard(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                height: 220,
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(imgPath), fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(entry.title, style: PlateText.title),
            if (entry.note.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(entry.note, style: PlateText.voice),
            ],
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  await widget.onDelete();
                  if (context.mounted) Navigator.of(context).pop();
                },
                icon: const Icon(
                  LucideIcons.trash2,
                  size: 16,
                  color: PlateColors.secondary,
                ),
                label: const Text(
                  '移除这条记录',
                  style: TextStyle(color: PlateColors.secondary, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

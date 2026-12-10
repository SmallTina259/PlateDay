import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/plateday_theme.dart';
import '../../widgets/plate_common_widgets.dart';

/// 贴纸微调工具条：擦除/补回切换 + 撤销/重置 + 边缘松紧滑块 + 画笔大小。
class StickerRefineBar extends StatelessWidget {
  const StickerRefineBar({
    super.key,
    required this.isRestoreMode,
    required this.threshold,
    required this.brushRadiusRatio,
    required this.canUndo,
    required this.canReset,
    required this.onModeChanged,
    required this.onThresholdChanged,
    required this.onThresholdChangeEnd,
    required this.onBrushSizeChanged,
    required this.onUndo,
    required this.onReset,
  });

  final bool isRestoreMode;
  final double threshold;
  final double brushRadiusRatio;
  final bool canUndo;
  final bool canReset;
  final ValueChanged<bool> onModeChanged;
  final ValueChanged<double> onThresholdChanged;
  final ValueChanged<double> onThresholdChangeEnd;
  final ValueChanged<double> onBrushSizeChanged;
  final VoidCallback onUndo;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return PlateCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: Column(
        children: [
          Row(
            children: [
              PlateChip(
                icon: LucideIcons.eraser,
                label: '擦掉多余',
                selected: !isRestoreMode,
                onTap: () => onModeChanged(false),
              ),
              const SizedBox(width: 8),
              PlateChip(
                icon: LucideIcons.paintbrush,
                label: '补回原图',
                selected: isRestoreMode,
                onTap: () => onModeChanged(true),
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: '撤销上一笔',
                onPressed: canUndo ? onUndo : null,
                icon: Icon(
                  LucideIcons.undo2,
                  size: 18,
                  color: canUndo ? PlateColors.ink : PlateColors.hairline,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: '重置微调',
                onPressed: canReset ? onReset : null,
                icon: Icon(
                  LucideIcons.rotateCcw,
                  size: 17,
                  color: canReset ? PlateColors.secondary : PlateColors.hairline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _CompactSliderRow(
            label: '边缘松紧',
            value: threshold,
            min: 0.06,
            max: 0.62,
            onChanged: onThresholdChanged,
            onChangeEnd: onThresholdChangeEnd,
          ),
          _CompactSliderRow(
            label: '画笔大小',
            value: brushRadiusRatio,
            min: 0.025,
            max: 0.11,
            onChanged: onBrushSizeChanged,
          ),
        ],
      ),
    );
  }
}

class _CompactSliderRow extends StatelessWidget {
  const _CompactSliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.onChangeEnd,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 58,
          child: Text(label, style: PlateText.meta),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: PlateColors.ink,
              inactiveTrackColor: PlateColors.hairline,
              thumbColor: PlateColors.ink,
              overlayColor: PlateColors.ink.withValues(alpha: 0.08),
              trackHeight: 2.5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
        ),
      ],
    );
  }
}

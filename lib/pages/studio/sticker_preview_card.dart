import 'dart:typed_data';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/plateday_theme.dart';

/// 贴纸预览卡片：暖象牙发丝线容器，展示空态、加载态或带暖影的透明食物贴纸。
class StickerPreviewCard extends StatelessWidget {
  const StickerPreviewCard({
    super.key,
    required this.isBusy,
    required this.busyLabel,
    this.previewBytes,
    this.errorMessage,
    this.metaSummary,
  });

  final bool isBusy;
  final String busyLabel;
  final Uint8List? previewBytes;
  final String? errorMessage;
  final String? metaSummary;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: PlateColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PlateColors.hairline),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Expanded(child: Center(child: _buildBody())),
          if (metaSummary != null) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: PlateColors.hairline),
            const SizedBox(height: 10),
            Text(
              metaSummary!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: PlateColors.secondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (isBusy) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: PlateColors.clay,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            busyLabel,
            style: const TextStyle(fontSize: 15, color: PlateColors.secondary),
          ),
        ],
      );
    }

    if (errorMessage != null) {
      return Text(
        errorMessage!,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 14, color: PlateColors.clay),
      );
    }

    if (previewBytes == null) {
      return const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.utensils, size: 32, color: PlateColors.tertiary),
          SizedBox(height: 12),
          Text(
            '拍一张或从相册选一张食物照片',
            style: TextStyle(fontSize: 16, color: PlateColors.ink),
          ),
          SizedBox(height: 6),
          Text(
            '自动抠出食物主体 · 生成纯白描边 WebP 贴纸',
            style: TextStyle(fontSize: 13, color: PlateColors.tertiary),
          ),
        ],
      );
    }

    return Transform.rotate(
      angle: -0.035,
      child: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: PlateColors.ink.withValues(alpha: 0.12),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Image.memory(previewBytes!, fit: BoxFit.contain),
      ),
    );
  }
}

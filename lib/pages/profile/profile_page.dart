import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/meal_providers.dart';
import '../../theme/plateday_theme.dart';
import '../../widgets/plate_common_widgets.dart';

/// 我的设置页（Tab 3）：白色 r18 设置组 + 极简底部落款（colophon）。
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs =
        ref.watch(userPreferencesProvider).value ?? const UserPreferences();
    final totalCount = ref.watch(totalMealCountProvider).value ?? 0;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            const PlateKicker(label: 'PlateDay · 偏好'),
            const SizedBox(height: 8),
            const Text('我的', style: PlateText.display),
            const SizedBox(height: 24),
            PlateCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingToggleRow(
                    icon: LucideIcons.sticker,
                    title: '默认开启贴纸纯白描边',
                    value: prefs.defaultWhiteBorder,
                    onChanged: (v) => ref
                        .read(userPreferencesProvider.notifier)
                        .setWhiteBorder(v),
                  ),
                  const Divider(
                    height: 1,
                    indent: 16,
                    color: PlateColors.hairline,
                  ),
                  _SettingToggleRow(
                    icon: LucideIcons.rotateCw,
                    title: '餐盘贴纸自然随机倾角',
                    value: prefs.enableNaturalTilt,
                    onChanged: (v) => ref
                        .read(userPreferencesProvider.notifier)
                        .setNaturalTilt(v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            PlateCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingInfoRow(
                    icon: LucideIcons.bookOpen,
                    title: '累计收集贴纸',
                    trailing: '$totalCount 张',
                  ),
                  const Divider(
                    height: 1,
                    indent: 16,
                    color: PlateColors.hairline,
                  ),
                  const _SettingInfoRow(
                    icon: LucideIcons.cpu,
                    title: '离线分割引擎',
                    trailing: 'LiteRT U²-Netp',
                  ),
                  const Divider(
                    height: 1,
                    indent: 16,
                    color: PlateColors.hairline,
                  ),
                  const _SettingInfoRow(
                    icon: LucideIcons.hardDrive,
                    title: '图片存储格式',
                    trailing: 'WebP 透明压缩',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 56),
            const Column(
              children: [
                Icon(LucideIcons.utensils, size: 22, color: PlateColors.clay),
                SizedBox(height: 8),
                Text('PlateDay', style: PlateText.voice),
                SizedBox(height: 2),
                Text('0.1.0-fix1 · 暖纸饮食贴纸手账', style: PlateText.meta),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingToggleRow extends StatelessWidget {
  const _SettingToggleRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Icon(icon, size: 17, color: PlateColors.tertiary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: PlateText.body.copyWith(color: PlateColors.ink),
              ),
            ),
            Switch.adaptive(
              value: value,
              activeTrackColor: PlateColors.ink,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingInfoRow extends StatelessWidget {
  const _SettingInfoRow({
    required this.icon,
    required this.title,
    required this.trailing,
  });

  final IconData icon;
  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Icon(icon, size: 17, color: PlateColors.tertiary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: PlateText.body.copyWith(color: PlateColors.ink),
              ),
            ),
            Text(trailing, style: PlateText.meta),
          ],
        ),
      ),
    );
  }
}

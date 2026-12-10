import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../pages/album/album_page.dart';
import '../pages/profile/profile_page.dart';
import '../pages/studio/sticker_studio_page.dart';
import '../pages/today/today_page.dart';
import '../theme/plateday_theme.dart';

final appRouter = GoRouter(
  initialLocation: '/today',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return _PlateDayShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/today',
              builder: (context, state) => const TodayPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/album',
              builder: (context, state) => const AlbumPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfilePage(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/studio',
      builder: (context, state) => const StickerStudioPage(),
    ),
  ],
);

/// 极简底部导航壳：实底 #FAF9F5 + 顶部 1dp 发丝线 + 纯线条图标 + 墨黑选中点。
class _PlateDayShell extends StatelessWidget {
  const _PlateDayShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _items = [
    (icon: LucideIcons.utensils, label: '今日'),
    (icon: LucideIcons.bookOpen, label: '贴纸册'),
    (icon: LucideIcons.user, label: '我的'),
  ];

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: PlateColors.canvas,
          border: Border(top: BorderSide(color: PlateColors.hairline)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 58,
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => navigationShell.goBranch(
                        i,
                        initialLocation: i == currentIndex,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _items[i].icon,
                            size: 21,
                            color: i == currentIndex
                                ? PlateColors.ink
                                : PlateColors.tertiary,
                          ),
                          const SizedBox(height: 5),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: i == currentIndex ? 4 : 0,
                            height: i == currentIndex ? 4 : 0,
                            decoration: const BoxDecoration(
                              color: PlateColors.ink,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

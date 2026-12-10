import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_router.dart';
import 'theme/plateday_theme.dart';

void main() {
  runApp(const ProviderScope(child: PlateDayApp()));
}

class PlateDayApp extends StatelessWidget {
  const PlateDayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'PlateDay',
      debugShowCheckedModeBanner: false,
      theme: buildPlateDayTheme(),
      routerConfig: appRouter,
    );
  }
}

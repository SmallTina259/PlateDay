import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'pages/sticker_lab_page.dart';
import 'theme/plateday_theme.dart';

void main() {
  runApp(const ProviderScope(child: PlateDayApp()));
}

class PlateDayApp extends StatelessWidget {
  const PlateDayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PlateDay',
      debugShowCheckedModeBanner: false,
      theme: buildPlateDayTheme(),
      home: const StickerLabPage(),
    );
  }
}

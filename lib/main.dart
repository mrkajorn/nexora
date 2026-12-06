import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/kairo_theme.dart';
import 'features/ai_advisor/presentation/providers/ai_insight_providers.dart';
import 'features/shell/presentation/screens/adaptive_main_layout.dart';
import 'features/shell/presentation/widgets/kairo_intro_and_settings.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: KairoApp(),
    ),
  );
}

class KairoApp extends ConsumerWidget {
  const KairoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final fontScale = ref.watch(
      appSettingsProvider.select((KairoAppSettings s) => s.fontScale),
    );
    return MaterialApp(
      title: 'NEXORA — แพลตฟอร์มวิเคราะห์การลงทุน AI ระดับมืออาชีพ',
      debugShowCheckedModeBanner: false,
      theme: KairoTheme.light(),
      darkTheme: KairoTheme.dark(),
      themeMode: themeMode,
      builder: (BuildContext context, Widget? child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(fontScale)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const AdaptiveMainLayout(),
    );
  }
}

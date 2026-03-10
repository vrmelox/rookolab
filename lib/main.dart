import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/onboarding_provider.dart';
import 'features/settings/settings_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final onboardingDone = prefs.getBool('onboarding_done') ?? false;
  final themeMode = ThemeModeNotifier.decode(prefs.getString('theme_mode'));

  runApp(
    ProviderScope(
      overrides: [
        onboardingDoneProvider.overrideWithValue(onboardingDone),
        initialThemeModeProvider.overrideWithValue(themeMode),
      ],
      child: RookolabApp(onboardingDone: onboardingDone),
    ),
  );
}

class RookolabApp extends ConsumerStatefulWidget {
  const RookolabApp({super.key, required this.onboardingDone});
  final bool onboardingDone;

  @override
  ConsumerState<RookolabApp> createState() => _RookolabAppState();
}

class _RookolabAppState extends ConsumerState<RookolabApp> {
  late final _router = buildRouter(
    initialLocation: widget.onboardingDone ? '/' : '/onboarding',
  );

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeNotifierProvider);

    return MaterialApp.router(
      title: 'Rookolab',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: _router,
    );
  }
}

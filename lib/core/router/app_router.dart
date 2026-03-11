import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../features/home/home_screen.dart';
import '../../features/files/files_screen.dart';
import '../../features/notebook/viewer/notebook_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/settings/settings_screen.dart';

GoRouter buildRouter({required String initialLocation}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: '/files',
          builder: (context, state) => const FilesScreen(),
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/notebook/:path',
      builder: (context, state) {
        final notebookPath =
            Uri.decodeComponent(state.pathParameters['path']!);
        return NotebookScreen(path: notebookPath);
      },
    ),
  ],
);

/// Shell avec bottom navigation bar partagée
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  static const _tabs = [
    (path: '/', icon: Symbols.home_rounded, activeIcon: Symbols.home_rounded, label: 'Accueil'),
    (path: '/files', icon: Symbols.folder_rounded, activeIcon: Symbols.folder_rounded, label: 'Fichiers'),
    (path: '/settings', icon: Symbols.settings_rounded, activeIcon: Symbols.settings_rounded, label: 'Réglages'),
  ];

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final currentIndex =
        _tabs.indexWhere((t) => t.path == location).clamp(0, _tabs.length - 1);

    return Scaffold(
      body: child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (i) => context.go(_tabs[i].path),
        items: _tabs
            .map((t) => BottomNavigationBarItem(
                  icon: Icon(t.icon),
                  activeIcon: Icon(t.activeIcon),
                  label: t.label,
                ))
            .toList(),
      ),
    );
  }
}

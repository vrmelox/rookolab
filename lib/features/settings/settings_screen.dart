import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeNotifierProvider);

    final themeLabel = switch (themeMode) {
      ThemeMode.light  => 'Clair',
      ThemeMode.dark   => 'Sombre',
      ThemeMode.system => 'Système',
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: ListView(
        children: [
          const _SectionHeader('Compte'),
          _SettingsTile(
            icon: Symbols.workspace_premium_rounded,
            iconColor: AppColors.orange,
            title: 'Rookolab Pro',
            subtitle: 'Exécution Python, kernel distant, Drive écriture',
            onTap: () {},
          ),
          const Divider(height: 1),
          const _SectionHeader('Apparence'),
          _SettingsTile(
            icon: Symbols.dark_mode_rounded,
            iconColor: AppColors.blue,
            title: 'Thème',
            subtitle: themeLabel,
            onTap: () => _showThemePicker(context, ref, themeMode),
          ),
          const Divider(height: 1),
          const _SectionHeader('À propos'),
          _SettingsTile(
            icon: Symbols.info_rounded,
            iconColor: AppColors.textMuted,
            title: 'Version',
            subtitle: '1.0.0',
            onTap: null,
          ),
        ],
      ),
    );
  }

  void _showThemePicker(BuildContext context, WidgetRef ref, ThemeMode current) {
    showModalBottomSheet(
      context: context,
      builder: (_) => _ThemePickerSheet(current: current, ref: ref),
    );
  }
}

class _ThemePickerSheet extends StatelessWidget {
  const _ThemePickerSheet({required this.current, required this.ref});
  final ThemeMode current;
  final WidgetRef ref;

  static const _options = [
    (mode: ThemeMode.system, label: 'Système',  icon: Symbols.brightness_auto_rounded),
    (mode: ThemeMode.light,  label: 'Clair',    icon: Symbols.light_mode_rounded),
    (mode: ThemeMode.dark,   label: 'Sombre',   icon: Symbols.dark_mode_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderLight,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text('Thème', style: AppTypography.h3),
          const SizedBox(height: 8),
          for (final opt in _options)
            ListTile(
              leading: Icon(
                opt.icon,
                color: current == opt.mode ? AppColors.blue : AppColors.textMuted,
              ),
              title: Text(opt.label, style: AppTypography.body),
              trailing: current == opt.mode
                  ? const Icon(Symbols.check_rounded, color: AppColors.blue)
                  : null,
              onTap: () {
                ref.read(themeModeNotifierProvider.notifier).setTheme(opt.mode);
                Navigator.pop(context);
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
      child: Text(
        title.toUpperCase(),
        style: AppTypography.labelSmall.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: iconColor, size: 22),
      title: Text(title, style: AppTypography.body),
      subtitle: Text(subtitle,
          style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted)),
      trailing: onTap != null
          ? const Icon(Symbols.chevron_right_rounded,
              size: 20, color: AppColors.textMuted)
          : null,
      onTap: onTap,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'onboarding_provider.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = [
    _PageData(
      index: 0,
      title: 'Rookolab',
      subtitle: 'Le Jupyter Notebook\npour Android.',
      description:
          'Lisez, éditez et exécutez vos notebooks .ipynb directement sur votre téléphone.',
      color: AppColors.blue,
      icon: Symbols.description_rounded,
    ),
    _PageData(
      index: 1,
      title: 'Vos notebooks,\npartout.',
      subtitle: '',
      description:
          'Importez depuis votre stockage local ou connectez Google Drive pour accéder à tous vos fichiers.',
      color: AppColors.green,
      icon: Symbols.folder_open_rounded,
    ),
    _PageData(
      index: 2,
      title: 'Prêt.',
      subtitle: '',
      description:
          'Créez votre premier notebook ou importez un fichier .ipynb existant.',
      color: AppColors.orange,
      icon: Symbols.check_circle_rounded,
    ),
  ];

  void _next() {
    if (_page < _pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    await ref.read(onboardingNotifierProvider.notifier).markDone();
    if (mounted) context.go('/');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      body: SafeArea(
        child: Column(
          children: [
            // Skip
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 8, right: 16),
                child: _page < _pages.length - 1
                    ? TextButton(
                        onPressed: _finish,
                        child: Text(
                          'Passer',
                          style: AppTypography.label
                              .copyWith(color: AppColors.textMuted),
                        ),
                      )
                    : const SizedBox(height: 36),
              ),
            ),

            // Pages
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                itemCount: _pages.length,
                itemBuilder: (_, i) => _OnboardingPage(data: _pages[i]),
              ),
            ),

            // Indicateurs
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _pages.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _page
                          ? _pages[_page].color
                          : AppColors.borderLight,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),

            // Bouton
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: _pages[_page].color,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    _page < _pages.length - 1 ? 'Continuer' : 'Commencer',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

// ─── Page individuelle ────────────────────────────────────────────────────────

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.data});
  final _PageData data;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icône dans un carré coloré
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(data.icon, size: 48, color: data.color),
          ),
          const SizedBox(height: 40),

          // Titre
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: AppTypography.h1.copyWith(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.textDark : AppColors.textLight,
            ),
          ),

          if (data.subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              data.subtitle,
              textAlign: TextAlign.center,
              style: AppTypography.h2.copyWith(color: data.color),
            ),
          ],

          const SizedBox(height: 20),

          // Description
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: AppColors.textMuted,
              height: 1.7,
            ),
          ),

          // Page 1 : aperçu des cellules colorées
          if (data.index == 1) ...[
            const SizedBox(height: 32),
            _CellPreview(),
          ],
        ],
      ),
    );
  }
}

/// Aperçu visuel des 3 types de cellules — page "Vos notebooks"
class _CellPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        _PreviewCell(
          label: 'markdown',
          color: AppColors.green,
          text: '# Titre du notebook',
          isDark: isDark,
        ),
        const SizedBox(height: 6),
        _PreviewCell(
          label: 'code',
          color: AppColors.blue,
          text: 'import numpy as np',
          isDark: isDark,
          isCode: true,
        ),
        const SizedBox(height: 6),
        _PreviewCell(
          label: 'output',
          color: AppColors.orange,
          text: 'Hello, Rookolab!',
          isDark: isDark,
          isCode: true,
        ),
      ],
    );
  }
}

class _PreviewCell extends StatelessWidget {
  const _PreviewCell({
    required this.label,
    required this.color,
    required this.text,
    required this.isDark,
    this.isCode = false,
  });

  final String label;
  final Color color;
  final String text;
  final bool isDark;
  final bool isCode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceSecDark : AppColors.surfaceSecLight,
        border: Border(left: BorderSide(color: color, width: 3)),
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(6),
          bottomRight: Radius.circular(6),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(label,
                style: AppTypography.labelSmall.copyWith(color: color)),
          ),
          const SizedBox(width: 10),
          Text(
            text,
            style: isCode ? AppTypography.code : AppTypography.body,
          ),
        ],
      ),
    );
  }
}

// ─── Données ──────────────────────────────────────────────────────────────────

class _PageData {
  final int index;
  final String title;
  final String subtitle;
  final String description;
  final Color color;
  final IconData icon;

  const _PageData({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.color,
    required this.icon,
  });
}

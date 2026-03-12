import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/storage/file_repository.dart';
import '../../core/storage/storage_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'home_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rookolab'),
        actions: [
          IconButton(
            icon: const Icon(Symbols.search_rounded),
            onPressed: () {},
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _QuickActions()),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text('Récents', style: AppTypography.h3),
            ),
          ),
          _RecentList(),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

class _QuickActions extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: _ActionCard(
              icon: Symbols.add_rounded,
              label: 'Nouveau',
              color: AppColors.blue,
              onTap: () async {
                final repo = ref.read(fileRepositoryProvider);
                final path = await repo.createNotebook('nouveau_notebook');
                if (context.mounted) {
                  context.push('/notebook/${Uri.encodeComponent(path)}');
                  ref.invalidate(recentNotebooksProvider);
                }
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionCard(
              icon: Symbols.upload_file_rounded,
              label: 'Importer',
              color: AppColors.green,
              onTap: () async {
                final repo = ref.read(fileRepositoryProvider);
                final path = await repo.importNotebook();
                if (path != null && context.mounted) {
                  context.push('/notebook/${Uri.encodeComponent(path)}');
                  ref.invalidate(recentNotebooksProvider);
                }
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionCard(
              icon: Symbols.cloud_rounded,
              label: 'Drive',
              color: AppColors.orange,
              onTap: () => context.go('/files'),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(recentNotebooksProvider);

    return async.when(
      loading: () => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (e, _) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Erreur : $e',
              style: AppTypography.body.copyWith(color: AppColors.textMuted)),
        ),
      ),
      data: (notebooks) {
        if (notebooks.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
              child: Column(
                children: [
                  const Icon(Symbols.description_rounded,
                      size: 48, color: AppColors.textMuted),
                  const SizedBox(height: 12),
                  Text(
                    'Aucun notebook récent.\nCréez ou importez un fichier .ipynb.',
                    textAlign: TextAlign.center,
                    style: AppTypography.body
                        .copyWith(color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          );
        }
        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, i) =>
                _NotebookTile(notebook: notebooks[i], ref: ref),
            childCount: notebooks.length,
          ),
        );
      },
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceSecDark : AppColors.surfaceSecLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(label, style: AppTypography.label),
          ],
        ),
      ),
    );
  }
}

class _NotebookTile extends StatelessWidget {
  const _NotebookTile({required this.notebook, required this.ref});
  final NotebookFile notebook;
  final WidgetRef ref;

  String _relativeTime(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inDays == 0) return "Aujourd'hui";
    if (diff.inDays == 1) return 'Hier';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays} jours';
    return 'Il y a ${diff.inDays ~/ 7} semaine(s)';
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.blue.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Symbols.description_rounded,
            color: AppColors.blue, size: 20),
      ),
      title: Text(notebook.name, style: AppTypography.body),
      subtitle: Text(
        _relativeTime(notebook.modifiedAt),
        style:
            AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
      ),
      trailing: const Icon(Symbols.chevron_right_rounded,
          color: AppColors.textMuted, size: 20),
      onTap: () =>
          context.push('/notebook/${Uri.encodeComponent(notebook.path)}'),
    );
  }
}

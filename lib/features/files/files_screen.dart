import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/storage/file_repository.dart';
import '../../core/storage/storage_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'files_provider.dart';

class FilesScreen extends ConsumerWidget {
  const FilesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Fichiers'),
          bottom: const TabBar(
            labelColor: AppColors.blue,
            unselectedLabelColor: AppColors.textMuted,
            indicatorColor: AppColors.blue,
            indicatorWeight: 2,
            tabs: [
              Tab(text: 'Local'),
              Tab(text: 'Drive'),
              Tab(text: 'GitHub'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _LocalTab(),
            const _DriveTab(),
            const _GitHubTab(),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () async {
            final repo = ref.read(fileRepositoryProvider);
            final path = await repo.importNotebook();
            if (path != null && context.mounted) {
              ref.invalidate(localNotebooksProvider);
              context.push('/notebook/${Uri.encodeComponent(path)}');
            }
          },
          backgroundColor: AppColors.blue,
          child: const Icon(Symbols.add_rounded, color: Colors.white),
        ),
      ),
    );
  }
}

class _LocalTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(localNotebooksProvider);

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text('Erreur : $e',
            style: AppTypography.body.copyWith(color: AppColors.textMuted)),
      ),
      data: (notebooks) {
        if (notebooks.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Symbols.folder_open_rounded,
                      size: 48, color: AppColors.textMuted),
                  const SizedBox(height: 12),
                  Text(
                    'Aucun notebook local.\nAppuyez sur + pour en importer un.',
                    textAlign: TextAlign.center,
                    style: AppTypography.body
                        .copyWith(color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: notebooks.length,
          separatorBuilder: (_, __) =>
              const Divider(height: 1, indent: 72),
          itemBuilder: (context, i) =>
              _NotebookTile(notebook: notebooks[i], ref: ref),
        );
      },
    );
  }
}

class _NotebookTile extends StatelessWidget {
  const _NotebookTile({required this.notebook, required this.ref});
  final NotebookFile notebook;
  final WidgetRef ref;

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
        '${notebook.cellCount} cellules · ${notebook.kernelName}',
        style:
            AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
      ),
      trailing: IconButton(
        icon: const Icon(Symbols.more_vert_rounded,
            size: 18, color: AppColors.textMuted),
        onPressed: () => _showContextSheet(context, notebook),
      ),
      onTap: () =>
          context.push('/notebook/${Uri.encodeComponent(notebook.path)}'),
    );
  }

  void _showContextSheet(BuildContext context, NotebookFile notebook) {
    showModalBottomSheet(
      context: context,
      builder: (_) => _FileContextSheet(notebook: notebook, ref: ref),
    );
  }
}

class _FileContextSheet extends StatelessWidget {
  const _FileContextSheet({required this.notebook, required this.ref});
  final NotebookFile notebook;
  final WidgetRef ref;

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
          Text(notebook.name, style: AppTypography.h3),
          const SizedBox(height: 8),
          ListTile(
            leading:
                const Icon(Symbols.open_in_new_rounded, color: AppColors.blue),
            title: const Text('Ouvrir'),
            onTap: () {
              Navigator.pop(context);
              context
                  .push('/notebook/${Uri.encodeComponent(notebook.path)}');
            },
          ),
          ListTile(
            leading: const Icon(Symbols.drive_file_move_rounded,
                color: AppColors.green),
            title: const Text('Exporter vers Drive'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Symbols.share_rounded),
            title: const Text('Partager'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading:
                const Icon(Symbols.delete_rounded, color: Colors.red),
            title: const Text('Supprimer',
                style: TextStyle(color: Colors.red)),
            onTap: () async {
              Navigator.pop(context);
              await ref
                  .read(fileRepositoryProvider)
                  .deleteNotebook(notebook.path);
              ref.invalidate(localNotebooksProvider);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _GitHubTab extends StatelessWidget {
  const _GitHubTab();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FaIcon(FontAwesomeIcons.github,
                color: isDark ? AppColors.textDark : AppColors.textLight,
                size: 56),
            const SizedBox(height: 16),
            Text('GitHub', style: AppTypography.h2),
            const SizedBox(height: 8),
            Text(
              'Disponible dans une prochaine version.',
              style: AppTypography.body.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {},
              style: FilledButton.styleFrom(backgroundColor: AppColors.textLight),
              child: const Text('Connecter', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class _DriveTab extends StatelessWidget {
  const _DriveTab();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FaIcon(FontAwesomeIcons.googleDrive, color: AppColors.orange, size: 56),
            const SizedBox(height: 16),
            Text('Google Drive', style: AppTypography.h2),
            const SizedBox(height: 8),
            Text(
              'Connectez votre compte Google pour accéder à vos notebooks.',
              style: AppTypography.body.copyWith(color: AppColors.textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {},
              style: FilledButton.styleFrom(backgroundColor: AppColors.orange),
              child: const Text('Connecter'),
            ),
          ],
        ),
      ),
    );
  }
}

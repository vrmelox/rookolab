import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/storage/storage_providers.dart';
import '../../core/storage/file_repository.dart';

/// Notebooks récents pour l'écran Home
final recentNotebooksProvider = FutureProvider<List<NotebookFile>>((ref) {
  return ref.watch(fileRepositoryProvider).listRecent(limit: 10);
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/storage/storage_providers.dart';
import '../../core/storage/file_repository.dart';

/// Liste des notebooks locaux
final localNotebooksProvider = FutureProvider<List<NotebookFile>>((ref) {
  return ref.watch(fileRepositoryProvider).listNotebooks();
});

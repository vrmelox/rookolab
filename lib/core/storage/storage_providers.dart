import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'local_db.dart';
import 'file_repository.dart';

final localDbProvider = Provider<LocalDb>((ref) => LocalDb());

final fileRepositoryProvider = Provider<FileRepository>((ref) {
  return FileRepository(ref.watch(localDbProvider));
});

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../models/memo.dart';
import '../services/memo_service.dart';
import '../../../shared/services/database_service.dart';

final memoServiceProvider = Provider<MemoService>((ref) {
  final isar = ref.watch(databaseProvider);
  return MemoService(isar);
});

final memosProvider = StreamProvider<List<Memo>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);
  final memoService = ref.watch(memoServiceProvider);
  return memoService.watchMemos(user.uid);
});

final memoByIdProvider = FutureProvider.family<Memo?, String>((ref, id) {
  final memoService = ref.watch(memoServiceProvider);
  return memoService.getMemoById(id);
});

final memoSearchQueryProvider = StateProvider<String>((ref) => '');

final filteredMemosProvider = FutureProvider<List<Memo>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  final query = ref.watch(memoSearchQueryProvider);
  final memoService = ref.watch(memoServiceProvider);

  if (query.isEmpty) {
    return memoService.getMemos(user.uid);
  }
  return memoService.searchMemos(user.uid, query);
});

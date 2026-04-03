import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shared/services/mock_memo_service.dart';
import '../features/memo/models/memo_model.dart';

final mockMemoServiceProvider = Provider<MockMemoService>((ref) {
  return MockMemoService();
});

final memosWebProvider = StreamProvider<List<MemoData>>((ref) {
  final service = ref.watch(mockMemoServiceProvider);
  return service.watchMemos('mock-user');
});

final memoSearchQueryWebProvider = StateProvider<String>((ref) => '');

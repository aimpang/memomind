import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../shared/services/mock_thread_service.dart';
import '../shared/services/mock_claude_service.dart';

final mockThreadServiceProvider = Provider<MockThreadService>((ref) {
  return MockThreadService();
});

final mockClaudeServiceProvider = Provider<MockClaudeService>((ref) {
  return MockClaudeService();
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _claudeApiKeyKey = 'claude_api_key';
const _whisperApiKeyKey = 'whisper_api_key';

final _secureStorage = FlutterSecureStorage();

final claudeApiKeyProvider = StateProvider<String?>((ref) => null);
final whisperApiKeyProvider = StateProvider<String?>((ref) => null);

/// Load API keys from secure storage. Call during app init.
Future<void> loadApiKeys(ProviderContainer container) async {
  final claudeKey = await _secureStorage.read(key: _claudeApiKeyKey);
  final whisperKey = await _secureStorage.read(key: _whisperApiKeyKey);

  container.read(claudeApiKeyProvider.notifier).state = claudeKey;
  container.read(whisperApiKeyProvider.notifier).state = whisperKey;
}

Future<void> saveClaudeApiKey(WidgetRef ref, String key) async {
  await _secureStorage.write(key: _claudeApiKeyKey, value: key);
  ref.read(claudeApiKeyProvider.notifier).state = key;
}

Future<void> saveWhisperApiKey(WidgetRef ref, String key) async {
  await _secureStorage.write(key: _whisperApiKeyKey, value: key);
  ref.read(whisperApiKeyProvider.notifier).state = key;
}

Future<void> deleteClaudeApiKey(WidgetRef ref) async {
  await _secureStorage.delete(key: _claudeApiKeyKey);
  ref.read(claudeApiKeyProvider.notifier).state = null;
}

Future<void> deleteWhisperApiKey(WidgetRef ref) async {
  await _secureStorage.delete(key: _whisperApiKeyKey);
  ref.read(whisperApiKeyProvider.notifier).state = null;
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'features/memo/models/memo.dart';
import 'features/brainstorm/models/brainstorm_thread.dart';
import 'features/settings/providers/settings_provider.dart';
import 'shared/services/database_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();

  final dir = await getApplicationDocumentsDirectory();
  final isar = await Isar.open(
    [MemoSchema, BrainstormThreadSchema, MessageSchema],
    directory: dir.path,
  );

  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(isar),
    ],
  );

  // Load API keys before the app renders
  await loadApiKeys(container);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MemoMindApp(),
    ),
  );
}

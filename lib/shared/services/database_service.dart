import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

final databaseProvider = Provider<Isar>((ref) {
  throw UnimplementedError('Database must be initialized in main()');
});

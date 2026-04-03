import 'package:flutter_riverpod/flutter_riverpod.dart';

final isLoggedInProvider = StateProvider<bool>((ref) => false);

final currentUserNameProvider = StateProvider<String>((ref) => '');
final currentUserEmailProvider = StateProvider<String>((ref) => '');

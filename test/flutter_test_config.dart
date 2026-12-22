import 'dart:async';

import 'package:emupaint/data/lang.dart';

/// Testler Türkçe metinlere bakar; İngilizceyi lang_test.dart dener.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Lang.forceTurkish = true;
  await testMain();
}

// Design prototype for ADR-0002. Build as a second app, "SELA Coba":
// SELA_PROTO=1 flutter build apk --release -t lib/prototype/main_prototype.dart
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'prototype_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  runApp(const PrototypeApp());
}

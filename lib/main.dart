import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/mood_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final entry in {
      'Literata font (OFL)': 'assets/fonts/OFL-Literata.txt',
      'Lora font (OFL)': 'assets/fonts/OFL-Lora.txt',
      'Inter font (OFL)': 'assets/fonts/OFL-Inter.txt',
      'foliate-js (MIT)': 'assets/reader/foliate/LICENSE',
    }.entries) {
      final text = await rootBundle.loadString(entry.value);
      yield LicenseEntryWithLineBreaks([entry.key], text);
    }
  });
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MoodApp()));
}

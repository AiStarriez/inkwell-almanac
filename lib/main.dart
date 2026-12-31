import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'model/library.dart';
import 'providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  LicenseRegistry.addLicense(() async* {
    for (final font in ['ManufacturingConsent', 'OldStandardTT']) {
      yield LicenseEntryWithLineBreaks([
        font,
      ], await rootBundle.loadString('assets/fonts/$font-OFL.txt'));
    }
  });
  runApp(
    ProviderScope(
      overrides: [
        libraryProvider.overrideWithValue(await PuzzleLibrary.load()),
        prefsProvider.overrideWithValue(await SharedPreferences.getInstance()),
        deviceMakerProvider.overrideWithValue(await _deviceMaker()),
      ],
      child: const InkwellApp(),
    ),
  );
}

Future<String> _deviceMaker() async {
  if (!Platform.isAndroid) return '';
  try {
    final info = await DeviceInfoPlugin().androidInfo;
    return '${info.manufacturer} ${info.brand}';
  } catch (e) {
    debugPrint('Device maker unknown: $e');
    return '';
  }
}

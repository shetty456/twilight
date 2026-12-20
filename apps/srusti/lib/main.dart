import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/dinachari_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks([
      'Noto Sans Kannada',
      'Noto Serif Kannada',
    ], license);
    final barlow = await rootBundle.loadString('assets/fonts/OFL-Barlow.txt');
    yield LicenseEntryWithLineBreaks(['Barlow Condensed'], barlow);
  });
  runApp(const DinachariApp());
}

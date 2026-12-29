# Crash reporting

Configure each Android app with its own Firebase Android registration.

1. Register the app's Android application ID in Firebase. Put the downloaded
   `google-services.json` in that app's `android/app/` directory. Supply the
   file on any build machine because the repository ignores it.
2. Apply the Google Services and Firebase Crashlytics Gradle plugins to the
   Android app module. Deeksha's Android Gradle files show the setup.
3. Add the workspace package to the app's `pubspec.yaml`.

   ```yaml
   dependencies:
     crash_reporting:
       path: ../../packages/crash_reporting
   ```

4. Import the package and initialize reporting before `runApp`.

   ```dart
   import 'package:crash_reporting/crash_reporting.dart';

   // In main():
   WidgetsFlutterBinding.ensureInitialized();
   await CrashReporting.initialize();
   ```

The package reads the Android Firebase configuration and installs handlers
for uncaught Flutter errors. Android debug builds report to the project in
their configuration. Startup on web and other platforms skips reporting.

To report a handled exception, call
`await CrashReporting.recordError(error, stackTrace)` from its catch block.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/settings_service.dart';
import 'services/temp_files.dart';
import 'strings.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['YuNet face model'], await rootBundle.loadString('assets/face/LICENSE.txt'));
  });
  // Nothing is kept between runs: remove copies of photos from the last session.
  await TempFiles.clearAll();
  final settings = SettingsService();
  await settings.load();
  runApp(PhotoScrubApp(settings: settings));
}

class PhotoScrubApp extends StatefulWidget {
  final SettingsService settings;
  const PhotoScrubApp({super.key, required this.settings});

  @override
  State<PhotoScrubApp> createState() => _PhotoScrubAppState();
}

class _PhotoScrubAppState extends State<PhotoScrubApp> {
  /// Rebuilds the whole app after a language or theme change.
  void _refresh() => setState(() {});

  ThemeData _theme(Brightness b) => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: Color(0xFF0F766E), brightness: b),
  );

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: S.appName,
      debugShowCheckedModeBanner: false,
      themeMode: settings.themeMode,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: settings.onboardingDone
          ? HomeScreen(settings: settings, onLanguageChanged: _refresh)
          : Builder(
              builder: (context) => OnboardingScreen(
                settings: settings,
                onLanguageChanged: _refresh,
                onDone: () async {
                  await settings.setOnboardingDone(true);
                  if (!context.mounted) return;
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => HomeScreen(settings: settings, onLanguageChanged: _refresh),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

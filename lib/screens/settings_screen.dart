import 'package:material_ui/material_ui.dart';

import '../models/redaction.dart';
import '../services/app_share.dart';
import '../services/native_bridge.dart';
import '../services/settings_service.dart';
import '../strings.dart';
import '../widgets/style_selector.dart';
import 'onboarding_screen.dart';

class SettingsScreen extends StatefulWidget {
  final SettingsService settings;
  final VoidCallback onLanguageChanged;

  const SettingsScreen({super.key, required this.settings, required this.onLanguageChanged});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  SettingsService get _s => widget.settings;

  Widget _header(String text) => Padding(
    padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Theme.of(context).colorScheme.primary),
    ),
  );

  Widget _block(String title, Widget child) => Padding(
    padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text(title), SizedBox(height: 8), SizedBox(width: double.infinity, child: child)],
    ),
  );

  Future<void> _shareApp() async {
    final choice = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.link),
              title: Text(S.shareAppLink),
              onTap: () => Navigator.pop(c, 0),
            ),
            ListTile(
              leading: Icon(Icons.android),
              title: Text(S.shareAppApk),
              subtitle: Text(S.shareAppApkSub),
              onTap: () => Navigator.pop(c, 1),
            ),
          ],
        ),
      ),
    );
    try {
      if (choice == 0) await AppShare.shareLink();
      if (choice == 1) await AppShare.shareApk();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.shareFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.settings)),
      body: ListView(
        children: [
          _header(S.language),
          _block(
            S.language,
            SegmentedButton<AppLang>(
              segments: [
                ButtonSegment(value: AppLang.en, label: Text(S.langEnglish)),
                ButtonSegment(value: AppLang.tr, label: Text(S.langTurkish)),
              ],
              selected: {S.lang},
              onSelectionChanged: (v) async {
                await _s.setLanguage(v.first);
                widget.onLanguageChanged();
                setState(() {});
              },
            ),
          ),
          _header(S.appearance),
          _block(
            S.theme,
            SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto_outlined), label: Text(S.themeSystem)),
                ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_outlined), label: Text(S.themeLight)),
                ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_outlined), label: Text(S.themeDark)),
              ],
              selected: {_s.themeMode},
              onSelectionChanged: (v) async {
                await _s.setThemeMode(v.first);
                widget.onLanguageChanged();
                setState(() {});
              },
            ),
          ),
          _header(S.output),
          _block(
            S.fileType,
            SegmentedButton<OutputFormat>(
              segments: [
                ButtonSegment(value: OutputFormat.jpg, label: Text('JPG')),
                ButtonSegment(value: OutputFormat.png, label: Text('PNG')),
              ],
              selected: {_s.format},
              onSelectionChanged: (v) async {
                await _s.setFormat(v.first);
                setState(() {});
              },
            ),
          ),
          _block(
            S.maxSize,
            SegmentedButton<int>(
              segments: [
                for (final size in SettingsService.sizes) ButtonSegment(value: size, label: Text('$size px')),
              ],
              selected: {_s.maxSide},
              onSelectionChanged: (v) async {
                await _s.setMaxSide(v.first);
                setState(() {});
              },
            ),
          ),
          _block(
            S.defaultStyle,
            StyleSelector(
              value: _s.defaultStyle,
              onChanged: (RedactStyle v) async {
                await _s.setDefaultStyle(v);
                setState(() {});
              },
            ),
          ),
          _header(S.about),
          ListTile(
            leading: Icon(Icons.slideshow_outlined),
            title: Text(S.showTour),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (c) => OnboardingScreen(
                  settings: _s,
                  onLanguageChanged: () {
                    widget.onLanguageChanged();
                    setState(() {});
                  },
                  onDone: () => Navigator.of(c).pop(),
                ),
              ),
            ),
          ),
          ListTile(
            leading: Icon(Icons.ios_share),
            title: Text(S.shareApp),
            onTap: _shareApp,
          ),
          ListTile(
            leading: Icon(Icons.code),
            title: Text(S.sourceCode),
            subtitle: Text(S.githubUrl),
            onTap: () => NativeBridge.openUrl(S.githubUrl),
          ),
          ListTile(
            leading: Icon(Icons.info_outline),
            title: Text(S.version),
            subtitle: Text('${S.appVersion} · ${S.license}'),
          ),
        ],
      ),
    );
  }
}

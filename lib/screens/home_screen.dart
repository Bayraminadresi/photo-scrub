import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../main.dart';
import '../services/native_bridge.dart';
import '../services/settings_service.dart';
import '../strings.dart';
import 'batch_screen.dart';
import 'editor_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final SettingsService settings;
  final VoidCallback onLanguageChanged;

  const HomeScreen({super.key, required this.settings, required this.onLanguageChanged});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    _listenForShares();
  }

  Future<void> _listenForShares() async {
    final initial = await NativeBridge.initShare(_open);
    if (initial.isNotEmpty) _open(initial);
  }

  Future<void> _pick() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      // Android's photo picker: no storage permission, the app only sees the photos you choose.
      final files = await ImagePicker().pickMultiImage(requestFullMetadata: true);
      if (files.isNotEmpty) _open(files.map((f) => f.path).toList());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.pickFailed)));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  /// Opens the editor for one photo, the batch list for several.
  void _open(List<String> paths) {
    final nav = navigatorKey.currentState;
    if (nav == null || paths.isEmpty) return;
    nav.popUntil((r) => r.isFirst);
    nav.push(
      MaterialPageRoute(
        builder: (_) => paths.length == 1
            ? EditorScreen(path: paths.first, settings: widget.settings)
            : BatchScreen(paths: paths, settings: widget.settings),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(S.appName),
        actions: [
          IconButton(
            tooltip: S.settings,
            icon: Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SettingsScreen(
                  settings: widget.settings,
                  onLanguageChanged: () {
                    widget.onLanguageChanged();
                    setState(() {});
                  },
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(color: scheme.primaryContainer, shape: BoxShape.circle),
                    child: Icon(Icons.auto_fix_high, size: 56, color: scheme.onPrimaryContainer),
                  ),
                  SizedBox(height: 24),
                  Text(S.homeTitle, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
                  SizedBox(height: 8),
                  Text(
                    S.homeText,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  SizedBox(height: 28),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: Size(240, 56)),
                    onPressed: _picking ? null : _pick,
                    icon: Icon(Icons.photo_library_outlined),
                    label: Text(S.choosePhotos),
                  ),
                  SizedBox(height: 28),
                  Card.filled(
                    margin: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(Icons.share_outlined, color: scheme.primary),
                          title: Text(S.tipShare),
                        ),
                        ListTile(
                          leading: Icon(Icons.wifi_off, color: scheme.primary),
                          title: Text(S.tipOffline),
                        ),
                        ListTile(
                          leading: Icon(Icons.delete_sweep_outlined, color: scheme.primary),
                          title: Text(S.tipNothingKept),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../services/settings_service.dart';
import '../strings.dart';

/// First-run tour: a language page (English by default), three feature pages and
/// a privacy page. Also reachable from Settings.
class OnboardingScreen extends StatefulWidget {
  final SettingsService settings;
  final VoidCallback onDone;
  final VoidCallback onLanguageChanged;

  const OnboardingScreen({
    super.key,
    required this.settings,
    required this.onDone,
    required this.onLanguageChanged,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pages = PageController();
  int _index = 0;
  static const int _count = 5;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_index == _count - 1) {
      widget.onDone();
    } else {
      _pages.nextPage(duration: Duration(milliseconds: 300), curve: Curves.easeOutCubic);
    }
  }

  Widget _bubble(IconData icon, Color bg, Color fg, [double size = 112]) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
    child: Icon(icon, size: size / 2, color: fg),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final last = _index == _count - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.all(8),
                child: AnimatedOpacity(
                  opacity: last ? 0 : 1,
                  duration: Duration(milliseconds: 200),
                  child: TextButton(onPressed: last ? null : widget.onDone, child: Text(S.tourSkip)),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _count,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) => switch (i) {
                  0 => _languagePage(theme, scheme),
                  1 => _page(theme, scheme, Icons.location_on_outlined, scheme.errorContainer,
                      scheme.onErrorContainer, S.tour1Title, S.tour1Text),
                  2 => _page(theme, scheme, Icons.face_retouching_off, scheme.tertiaryContainer,
                      scheme.onTertiaryContainer, S.tour2Title, S.tour2Text),
                  3 => _page(theme, scheme, Icons.verified_outlined, scheme.secondaryContainer,
                      scheme.onSecondaryContainer, S.tour3Title, S.tour3Text),
                  _ => _privacyPage(theme, scheme),
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Row(
                children: [
                  for (var i = 0; i < _count; i++)
                    AnimatedContainer(
                      duration: Duration(milliseconds: 200),
                      margin: EdgeInsets.only(right: 6),
                      width: i == _index ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index ? scheme.primary : scheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  Spacer(),
                  FilledButton(onPressed: _next, child: Text(last ? S.tourStart : S.tourNext)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _page(ThemeData theme, ColorScheme scheme, IconData icon, Color bg, Color fg, String title, String text) =>
      SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        child: Column(
          children: [
            SizedBox(height: 40),
            _bubble(icon, bg, fg, 140),
            SizedBox(height: 40),
            Text(title, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
            SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      );

  Widget _privacyPage(ThemeData theme, ColorScheme scheme) {
    final points = <(IconData, String)>[
      (Icons.wifi_off, S.privacyNoInternet),
      (Icons.block, S.privacyNoTracking),
      (Icons.delete_sweep_outlined, S.privacyNothingKept),
      (Icons.lock_open_outlined, S.privacyNoPermissions),
      (Icons.code, S.privacyOpenSource),
    ];
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 28, vertical: 8),
      child: Column(
        children: [
          _bubble(Icons.verified_user_outlined, scheme.primaryContainer, scheme.onPrimaryContainer, 96),
          SizedBox(height: 16),
          Text(S.privacyTitle, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
          SizedBox(height: 16),
          Card.filled(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  for (final (icon, text) in points)
                    ListTile(
                      dense: true,
                      leading: Icon(icon, color: scheme.primary),
                      title: Text(text, style: theme.textTheme.bodyMedium),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _languagePage(ThemeData theme, ColorScheme scheme) {
    Widget option(AppLang lang, String label) {
      final selected = S.lang == lang;
      return Card(
        elevation: 0,
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? scheme.primary : Colors.transparent, width: 2),
        ),
        child: ListTile(
          contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          leading: Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          ),
          title: Text(label, style: theme.textTheme.titleMedium),
          onTap: () async {
            await widget.settings.setLanguage(lang);
            widget.onLanguageChanged();
            setState(() {});
          },
        ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      child: Column(
        children: [
          SizedBox(height: 40),
          _bubble(Icons.translate, scheme.primaryContainer, scheme.onPrimaryContainer),
          SizedBox(height: 32),
          Text(S.languageTitle, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
          SizedBox(height: 8),
          Text(
            S.languageText,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
          ),
          SizedBox(height: 24),
          option(AppLang.en, S.langEnglish),
          SizedBox(height: 8),
          option(AppLang.tr, S.langTurkish),
        ],
      ),
    );
  }
}

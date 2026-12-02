import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../services/settings_service.dart';
import '../strings.dart';
import '../widgets/tour_kit.dart';

/// First-run tour: welcome and language, three feature pages with drawings, privacy.
/// Also reachable from Settings.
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
  static const MethodChannel _channel = MethodChannel('photo_scrub/native');

  Future<void> _setLanguage(AppLang lang) async {
    await widget.settings.setLanguage(lang);
    widget.onLanguageChanged();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TourScaffold(
      skipLabel: S.tourSkip,
      nextLabel: S.tourNext,
      startLabel: S.tourStart,
      startIcon: Icons.photo_library_outlined,
      onDone: widget.onDone,
      pages: [
        TourPageData(
          panel: scheme.primaryContainer,
          art: TourAppIconArt(appName: S.appName, channel: _channel),
          title: S.welcomeTitle,
          text: S.welcomeText,
          extra: TourLanguageChoice<AppLang>(
            value: S.lang,
            options: [(AppLang.en, S.langEnglish), (AppLang.tr, S.langTurkish)],
            onChanged: _setLanguage,
          ),
        ),
        TourPageData(panel: scheme.errorContainer, art: const _HiddenDataArt(), title: S.tour1Title, text: S.tour1Text),
        TourPageData(panel: scheme.tertiaryContainer, art: const _HideFacesArt(), title: S.tour2Title, text: S.tour2Text),
        TourPageData(panel: scheme.secondaryContainer, art: const _CleanCopyArt(), title: S.tour3Title, text: S.tour3Text),
        TourPageData(
          panel: scheme.primaryContainer,
          art: TourPrivacyArt(
            chips: [
              (Icons.wifi_off, S.chipNoInternet),
              (Icons.lock_open_outlined, S.chipNoPermissions),
              (Icons.delete_sweep_outlined, S.chipNothingKept),
              (Icons.code, S.chipOpenSource),
            ],
          ),
          title: S.privacyTitle,
          text: S.privacyText,
        ),
      ],
    );
  }
}

// Drawings, each on a 280 x 230 canvas.

/// A small landscape photo: sky, sun and two hills, with optional people in front.
class _Photo extends StatelessWidget {
  final double width;
  final double height;
  final Widget? overlay;
  const _Photo({required this.width, required this.height, this.overlay});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 5))],
      ),
      padding: const EdgeInsets.all(6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const CustomPaint(painter: _LandscapePainter()),
            ?overlay,
          ],
        ),
      ),
    );
  }
}

class _LandscapePainter extends CustomPainter {
  const _LandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF9ED8F5));
    canvas.drawCircle(Offset(w * 0.78, h * 0.25), h * 0.11, Paint()..color = const Color(0xFFFFD54F));
    final back = Path()
      ..moveTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.28, h * 0.38, w * 0.58, h * 0.7)
      ..lineTo(w, h * 0.62)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(back, Paint()..color = const Color(0xFF66BB6A));
    final front = Path()
      ..moveTo(0, h * 0.86)
      ..quadraticBezierTo(w * 0.55, h * 0.66, w, h * 0.84)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(front, Paint()..color = const Color(0xFF388E3C));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A photo with the hidden data it carries: place, phone and time.
class _HiddenDataArt extends StatelessWidget {
  const _HiddenDataArt();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned(left: 30, top: 34, child: _Photo(width: 170, height: 130)),
        Positioned(
          right: 4,
          top: 6,
          child: TourChip(icon: Icons.location_on, label: '41.01, 28.97', iconColor: scheme.error),
        ),
        Positioned(
          right: 0,
          top: 92,
          child: TourChip(icon: Icons.smartphone, label: 'Pixel 8', iconColor: scheme.error),
        ),
        Positioned(
          left: 72,
          bottom: 6,
          child: TourChip(icon: Icons.schedule, label: '14:32 · 12.05', iconColor: scheme.error),
        ),
      ],
    );
  }
}

/// People in a photo: one face pixelated, one covered with a black box.
class _HideFacesArt extends StatelessWidget {
  const _HideFacesArt();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: _Photo(
        width: 230,
        height: 176,
        overlay: CustomPaint(painter: _PeoplePainter()),
      ),
    );
  }
}

class _PeoplePainter extends CustomPainter {
  const _PeoplePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final skin = Paint()..color = const Color(0xFFFFCC80);
    // Two people from the shoulders up.
    for (final (cx, shirt) in [(w * 0.32, const Color(0xFF5C6BC0)), (w * 0.7, const Color(0xFFEF5350))]) {
      final body = RRect.fromRectAndCorners(
        Rect.fromCenter(center: Offset(cx, h * 0.88), width: w * 0.3, height: h * 0.44),
        topLeft: const Radius.circular(30),
        topRight: const Radius.circular(30),
      );
      canvas.drawRRect(body, Paint()..color = shirt);
      canvas.drawCircle(Offset(cx, h * 0.5), h * 0.15, skin);
    }
    // Left face: pixelated.
    final cell = h * 0.075;
    final left = w * 0.32 - cell * 2;
    final top = h * 0.5 - cell * 2;
    const tones = [Color(0xFFFFB74D), Color(0xFFFFCC80), Color(0xFFE0A060), Color(0xFFFFD9A0), Color(0xFF8D6E63)];
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        canvas.drawRect(
          Rect.fromLTWH(left + c * cell, top + r * cell, cell + 0.5, cell + 0.5),
          Paint()..color = tones[(r * 3 + c * 2) % tones.length],
        );
      }
    }
    // Right face: black box.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.7, h * 0.5), width: h * 0.34, height: h * 0.2),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF111111),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The original with hidden data next to a clean, checked copy.
class _CleanCopyArt extends StatelessWidget {
  const _CleanCopyArt();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _Photo(width: 100, height: 80),
            const SizedBox(height: 10),
            for (final (icon, label) in const [(Icons.location_on, 'GPS'), (Icons.smartphone, 'Model'), (Icons.schedule, '14:32')])
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 14, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                        decoration: TextDecoration.lineThrough,
                        decorationThickness: 2,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(width: 12),
        const TourArrow(),
        const SizedBox(width: 12),
        Stack(
          clipBehavior: Clip.none,
          children: [
            const _Photo(width: 120, height: 96),
            Positioned(
              right: -10,
              top: -10,
              child: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(color: Color(0xFF2E7D32), shape: BoxShape.circle),
                child: const Icon(Icons.check, color: Colors.white, size: 26),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

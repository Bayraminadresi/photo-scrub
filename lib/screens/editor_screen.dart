import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../image/redactor.dart';
import '../models/photo_metadata.dart';
import '../models/redaction.dart';
import '../services/native_bridge.dart';
import '../services/scrubber.dart';
import '../services/settings_service.dart';
import '../strings.dart';
import '../widgets/metadata_sheet.dart';
import '../widgets/style_selector.dart';

/// What the editor hands back to the batch list when it closes.
class EditorResult {
  final List<Region> regions;

  /// The photo was saved with exactly these regions, so "Save all" can skip it.
  final bool saved;

  /// The marks were changed in this visit.
  final bool changed;

  const EditorResult(this.regions, {required this.saved, required this.changed});
}

/// One photo: see its hidden data, mark areas to hide, then save or share a clean copy.
class EditorScreen extends StatefulWidget {
  final String path;
  final SettingsService settings;

  /// Areas marked earlier (when reopened from the batch list).
  final List<Region> initialRegions;

  /// Opened from the batch list: the marks are kept there, so leaving needs no warning.
  final bool fromBatch;

  const EditorScreen({
    super.key,
    required this.path,
    required this.settings,
    this.initialRegions = const [],
    this.fromBatch = false,
  });

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  /// Longest side of the on-screen preview. The saved file uses the full size.
  static const int _previewSide = 1600;

  RgbaImage? _original;
  ui.Image? _shown;
  PhotoMetadata? _meta;
  String? _error;

  late final List<Region> _regions = List<Region>.of(widget.initialRegions);

  /// Marks changed since the last save or share.
  bool _dirty = false;

  /// Saved to the gallery with the current marks.
  bool _saved = false;

  /// Marks were changed at any time in this visit.
  bool _changedOnce = false;
  int? _selected;
  late RedactStyle _style = widget.settings.defaultStyle;
  Offset? _dragStart;
  Offset? _dragNow;

  /// Zoom of the photo view (viewport coordinates). One finger marks, two fingers zoom and move.
  Matrix4 _view = Matrix4.identity();
  Matrix4 _zoomStartView = Matrix4.identity();
  Offset _zoomStartFocal = Offset.zero;
  bool _zooming = false;

  /// After a two-finger gesture, ignore the remaining finger until all fingers are up.
  bool _waitForAllUp = false;

  bool _findingFaces = false;
  bool _working = false;
  int _renderGen = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _shown?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        NativeBridge.loadImage(widget.path, _previewSide),
        NativeBridge.readMetadata(widget.path),
      ]);
      _original = results[0] as RgbaImage;
      _meta = results[1] as PhotoMetadata;
      await _render();
    } catch (e) {
      if (mounted) setState(() => _error = S.openFailed);
    }
  }

  /// Applies the regions to a copy of the preview pixels and shows the result.
  Future<void> _render() async {
    final src = _original;
    if (src == null) return;
    final gen = ++_renderGen;
    final regions = List<Region>.of(_regions);
    final Uint8List px = regions.isEmpty ? src.rgba : await redactCopy(src.rgba, src.width, src.height, regions);
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(px, src.width, src.height, ui.PixelFormat.rgba8888, completer.complete);
    final img = await completer.future;
    if (!mounted || gen != _renderGen) {
      img.dispose();
      return;
    }
    final old = _shown;
    setState(() => _shown = img);
    old?.dispose();
  }

  void _changed() {
    _dirty = true;
    _changedOnce = true;
    _saved = false;
    setState(() {});
    _render();
  }

  // ------------------------------------------------------------------ actions

  Future<void> _findFaces() async {
    setState(() => _findingFaces = true);
    try {
      final faces = await NativeBridge.detectFaces(widget.path);
      final fresh = faces.where((f) => !_regions.any((r) => r.auto && r.rect.overlaps(f.deflate(0.01))));
      for (final f in fresh) {
        _regions.add(Region(f, _style, auto: true));
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(faces.isEmpty ? S.facesNone : S.facesFound(faces.length))));
      _changed();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.facesFailed)));
      }
    } finally {
      if (mounted) setState(() => _findingFaces = false);
    }
  }

  void _setStyle(RedactStyle s) {
    _style = s;
    final i = _selected;
    if (i != null && i < _regions.length) {
      _regions[i] = _regions[i].copyWith(style: s);
      _changed();
    } else {
      setState(() {});
    }
  }

  void _deleteSelected() {
    final i = _selected;
    if (i == null || i >= _regions.length) return;
    _regions.removeAt(i);
    _selected = null;
    _changed();
  }

  /// Removes every marked area; the snack bar can bring them back.
  void _clearAll() {
    if (_regions.isEmpty) return;
    final removed = List<Region>.of(_regions);
    _regions.clear();
    _selected = null;
    _changed();
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(S.clearedAll(removed.length)),
        action: SnackBarAction(
          label: S.undo,
          onPressed: () {
            if (!mounted) return;
            _regions
              ..clear()
              ..addAll(removed);
            _changed();
          },
        ),
      ),
    );
  }

  void _undo() {
    if (_regions.isEmpty) return;
    _regions.removeLast();
    _selected = null;
    _changed();
  }

  /// Back button: hand the marks to the batch list, or warn before throwing them away.
  Future<void> _leave() async {
    final nav = Navigator.of(context);
    if (!widget.fromBatch && _dirty && _regions.isNotEmpty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(S.unsavedTitle),
          content: Text(S.unsavedText),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(S.stay)),
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text(S.discard)),
          ],
        ),
      );
      if (discard != true) return;
    }
    nav.pop(EditorResult(List<Region>.of(_regions), saved: _saved, changed: _changedOnce));
  }

  Future<void> _export({required bool share}) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      final result = await Scrubber.scrub(widget.path, _regions, widget.settings);
      if (share) {
        await Scrubber.share([result]);
        _dirty = false;
      } else {
        final ok = await Scrubber.save(result);
        if (!mounted) return;
        if (!ok) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.saveFailed)));
          return;
        }
        _dirty = false;
        _saved = true;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.savedVerified)));
      }
      if (!result.verifiedClean && mounted) {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(S.verifyWarnTitle),
            content: Text(S.verifyWarnText(result.after.fields.map((f) => f.label).join(', '))),
            actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(S.ok))],
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.saveFailed)));
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  // ------------------------------------------------------------------ gestures

  Offset _norm(Offset local, Size size) =>
      Offset((local.dx / size.width).clamp(0.0, 1.0), (local.dy / size.height).clamp(0.0, 1.0));

  void _tap(Offset p) {
    int? hit;
    for (var i = _regions.length - 1; i >= 0; i--) {
      if (_regions[i].contains(p)) {
        hit = i;
        break;
      }
    }
    setState(() {
      _selected = hit;
      if (hit != null) _style = _regions[hit].style;
    });
  }

  void _endDrag() {
    final a = _dragStart, b = _dragNow;
    _dragStart = null;
    _dragNow = null;
    if (a == null || b == null) {
      setState(() {});
      return;
    }
    final r = Region.fromPoints(a, b, _style);
    if (r.isTiny) {
      setState(() {});
      return;
    }
    _regions.add(r);
    _selected = _regions.length - 1;
    _changed();
  }

  void _startZoom(Offset focal) {
    _zooming = true;
    _zoomStartView = _view.clone();
    _zoomStartFocal = focal;
    // A second finger turns a started mark into a zoom.
    setState(() {
      _dragStart = null;
      _dragNow = null;
    });
  }

  void _zoomTo(Offset focal, double scale) {
    final start = _zoomStartView.getMaxScaleOnAxis();
    final s = (start * scale).clamp(1.0, 8.0) / start;
    final m = Matrix4.identity()
      ..translateByDouble(focal.dx, focal.dy, 0, 1)
      ..scaleByDouble(s, s, 1, 1)
      ..translateByDouble(-_zoomStartFocal.dx, -_zoomStartFocal.dy, 0, 1);
    setState(() => _view = m..multiply(_zoomStartView));
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopScope<EditorResult>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(S.editTitle),
          actions: [
            IconButton(tooltip: S.undo, onPressed: _regions.isEmpty ? null : _undo, icon: Icon(Icons.undo)),
            IconButton(
              tooltip: S.metaTitle,
              onPressed: _meta == null ? null : () => showMetadataSheet(context, _meta!),
              icon: Icon(Icons.info_outline),
            ),
          ],
        ),
        body: _error != null
            ? Center(
                child: Padding(padding: EdgeInsets.all(24), child: Text(_error!)),
              )
            : _shown == null
            ? Center(child: CircularProgressIndicator())
            : SafeArea(
                child: Column(
                  children: [
                    MetadataBanner(meta: _meta!, onTap: () => showMetadataSheet(context, _meta!)),
                    Expanded(child: _canvas(scheme)),
                    _toolbar(scheme),
                    _actions(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _canvas(ColorScheme scheme) {
    final img = _shown!;
    return Container(
      color: scheme.surfaceContainerHighest,
      child: LayoutBuilder(
        builder: (context, box) {
          final fit = applyBoxFit(
            BoxFit.contain,
            Size(img.width.toDouble(), img.height.toDouble()),
            box.biggest,
          ).destination;
          final origin = Offset((box.maxWidth - fit.width) / 2, (box.maxHeight - fit.height) / 2);
          Offset toImage(Offset viewport) {
            final p = MatrixUtils.transformPoint(Matrix4.inverted(_view), viewport);
            return _norm(p - origin, fit);
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tap(toImage(d.localPosition)),
            onScaleStart: (d) {
              if (_waitForAllUp) return;
              if (d.pointerCount >= 2) {
                _startZoom(d.localFocalPoint);
              } else {
                setState(() {
                  _dragStart = toImage(d.localFocalPoint);
                  _dragNow = _dragStart;
                });
              }
            },
            onScaleUpdate: (d) {
              if (_waitForAllUp) return;
              if (d.pointerCount >= 2 && !_zooming) _startZoom(d.localFocalPoint);
              if (_zooming) {
                _zoomTo(d.localFocalPoint, d.scale);
              } else if (_dragStart != null) {
                setState(() => _dragNow = toImage(d.localFocalPoint));
              }
            },
            onScaleEnd: (d) {
              if (_zooming || _waitForAllUp) {
                _zooming = false;
                _waitForAllUp = d.pointerCount > 0;
                if (_view.getMaxScaleOnAxis() <= 1.01) setState(() => _view = Matrix4.identity());
                return;
              }
              if (d.pointerCount == 0) {
                _endDrag();
              } else {
                setState(() {
                  _dragStart = null;
                  _dragNow = null;
                });
              }
            },
            child: ClipRect(
              child: Transform(
                transform: _view,
                child: Stack(
                  children: [
                    Positioned(
                      left: origin.dx,
                      top: origin.dy,
                      width: fit.width,
                      height: fit.height,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          RawImage(image: img, fit: BoxFit.fill),
                          CustomPaint(
                            painter: _OverlayPainter(
                              regions: _regions,
                              selected: _selected,
                              dragStart: _dragStart,
                              dragNow: _dragNow,
                              color: scheme.primary,
                              selectedColor: scheme.tertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _toolbar(ColorScheme scheme) {
    final hasSel = _selected != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _findingFaces ? null : _findFaces,
                  icon: _findingFaces
                      ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : Icon(Icons.face_retouching_off),
                  label: Text(S.findFaces, overflow: TextOverflow.ellipsis),
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _regions.isEmpty ? null : _clearAll,
                  icon: Icon(Icons.layers_clear_outlined),
                  label: Text(S.clearAll, overflow: TextOverflow.ellipsis),
                ),
              ),
              if (hasSel)
                IconButton(
                  tooltip: S.deleteArea,
                  onPressed: _deleteSelected,
                  icon: Icon(Icons.delete_outline, color: scheme.error),
                ),
            ],
          ),
          SizedBox(height: 8),
          StyleSelector(value: _style, onChanged: _setStyle),
          SizedBox(height: 4),
          Text(
            _regions.isEmpty ? S.hintDraw : (hasSel ? S.hintSelected : S.hintTapToSelect),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _actions() => Padding(
    padding: EdgeInsets.fromLTRB(12, 8, 12, 12),
    child: Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _working ? null : () => _export(share: true),
            icon: Icon(Icons.share_outlined),
            label: Text(S.shareClean),
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: FilledButton.icon(
            onPressed: _working ? null : () => _export(share: false),
            icon: _working
                ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(Icons.save_alt),
            label: Text(S.saveClean),
          ),
        ),
      ],
    ),
  );
}

/// Outlines of the marked areas and the rectangle being drawn.
class _OverlayPainter extends CustomPainter {
  final List<Region> regions;
  final int? selected;
  final Offset? dragStart;
  final Offset? dragNow;
  final Color color;
  final Color selectedColor;

  _OverlayPainter({
    required this.regions,
    required this.selected,
    required this.dragStart,
    required this.dragNow,
    required this.color,
    required this.selectedColor,
  });

  Rect _px(Rect r, Size s) => Rect.fromLTRB(r.left * s.width, r.top * s.height, r.right * s.width, r.bottom * s.height);

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color.withValues(alpha: 0.9);
    final sel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = selectedColor;
    for (var i = 0; i < regions.length; i++) {
      canvas.drawRect(_px(regions[i].rect, size), i == selected ? sel : line);
    }
    final a = dragStart, b = dragNow;
    if (a != null && b != null) {
      final r = _px(Rect.fromPoints(a, b), size);
      canvas.drawRect(r, Paint()..color = color.withValues(alpha: 0.25));
      canvas.drawRect(r, sel);
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) => true;
}

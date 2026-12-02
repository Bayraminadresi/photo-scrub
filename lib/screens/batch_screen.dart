import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/photo_metadata.dart';
import '../models/redaction.dart';
import '../services/native_bridge.dart';
import '../services/scrubber.dart';
import '../services/settings_service.dart';
import '../strings.dart';
import '../widgets/metadata_sheet.dart';
import 'editor_screen.dart';

/// Several photos at once: remove the hidden data from all of them.
class BatchScreen extends StatefulWidget {
  final List<String> paths;
  final SettingsService settings;

  const BatchScreen({super.key, required this.paths, required this.settings});

  @override
  State<BatchScreen> createState() => _BatchScreenState();
}

class _BatchScreenState extends State<BatchScreen> {
  final Map<String, PhotoMetadata> _meta = {};

  /// Areas marked per photo in the editor; "Save all" and "Share all" apply them too.
  final Map<String, List<Region>> _regions = {};

  /// Photos already saved from the editor with their current marks.
  final Set<String> _saved = {};
  int? _progress;

  @override
  void initState() {
    super.initState();
    _loadMeta();
  }

  Future<void> _loadMeta() async {
    for (final p in widget.paths) {
      try {
        final m = await NativeBridge.readMetadata(p);
        if (!mounted) return;
        setState(() => _meta[p] = m);
      } catch (_) {
        if (mounted) setState(() => _meta[p] = PhotoMetadata.empty);
      }
    }
  }

  Future<void> _edit(String path) async {
    final result = await Navigator.of(context).push<EditorResult>(
      MaterialPageRoute(
        builder: (_) => EditorScreen(
          path: path,
          settings: widget.settings,
          initialRegions: _regions[path] ?? const [],
          fromBatch: true,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _regions[path] = result.regions;
      if (result.saved) {
        _saved.add(path);
      } else if (result.changed) {
        _saved.remove(path);
      }
    });
  }

  int get _withLocation => _meta.values.where((m) => m.hasLocation).length;

  Future<void> _run({required bool share}) async {
    if (_progress != null) return;
    setState(() => _progress = 0);
    final results = <ScrubResult>[];
    var saved = 0, failed = 0, unverified = 0;
    for (final p in widget.paths) {
      // Already saved from the editor with the same marks: do not save a second copy.
      if (!share && _saved.contains(p)) {
        saved++;
        if (mounted) setState(() => _progress = _progress! + 1);
        continue;
      }
      try {
        final r = await Scrubber.scrub(p, _regions[p] ?? const [], widget.settings);
        if (!r.verifiedClean) unverified++;
        if (share) {
          results.add(r);
        } else if (await Scrubber.save(r)) {
          saved++;
          _saved.add(p);
        } else {
          failed++;
        }
      } catch (_) {
        failed++;
      }
      if (mounted) setState(() => _progress = _progress! + 1);
    }
    if (share && results.isNotEmpty) {
      try {
        await Scrubber.share(results);
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() => _progress = null);
    final msg = share
        ? S.batchShared(results.length, failed)
        : S.batchSaved(saved, failed);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(unverified > 0 ? '$msg ${S.batchUnverified(unverified)}' : msg)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = widget.paths.length;
    return Scaffold(
      appBar: AppBar(title: Text(S.batchTitle(total))),
      body: SafeArea(
        child: Column(
          children: [
            if (_meta.length == total)
              Material(
                color: _withLocation > 0 ? scheme.errorContainer : scheme.secondaryContainer,
                child: ListTile(
                  leading: Icon(
                    _withLocation > 0 ? Icons.location_on : Icons.info_outline,
                    color: _withLocation > 0 ? scheme.onErrorContainer : scheme.onSecondaryContainer,
                  ),
                  title: Text(
                    S.batchSummary(_withLocation, _meta.values.where((m) => !m.isEmpty).length),
                    style: TextStyle(
                      color: _withLocation > 0 ? scheme.onErrorContainer : scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.symmetric(vertical: 8),
                itemCount: total,
                separatorBuilder: (_, _) => Divider(height: 1, indent: 88),
                itemBuilder: (context, i) {
                  final path = widget.paths[i];
                  final m = _meta[path];
                  return ListTile(
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(path),
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        cacheWidth: 168,
                        errorBuilder: (_, _, _) => SizedBox(width: 56, height: 56, child: Icon(Icons.broken_image_outlined)),
                      ),
                    ),
                    title: Text(S.photoN(i + 1)),
                    subtitle: m == null
                        ? Text(S.reading)
                        : Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (_saved.contains(path))
                                Text(S.alreadySaved, style: TextStyle(color: scheme.primary))
                              else if ((_regions[path] ?? const []).isNotEmpty)
                                Text(S.areasHidden(_regions[path]!.length), style: TextStyle(color: scheme.primary)),
                              if (m.isEmpty) Text(S.metaNoneShort),
                              for (final c in m.categories)
                                Icon(
                                  categoryIcon(c),
                                  size: 18,
                                  color: c == MetaCategory.location ? scheme.error : scheme.onSurfaceVariant,
                                ),
                            ],
                          ),
                    trailing: Icon(Icons.edit_outlined),
                    onTap: () => _edit(path),
                  );
                },
              ),
            ),
            if (_progress != null)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    LinearProgressIndicator(value: _progress! / total),
                    SizedBox(height: 4),
                    Text(S.batchProgress(_progress!, total), style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            Padding(
              padding: EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _progress != null ? null : () => _run(share: true),
                      icon: Icon(Icons.share_outlined),
                      label: Text(S.shareAll),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _progress != null ? null : () => _run(share: false),
                      icon: Icon(Icons.save_alt),
                      label: Text(S.saveAll),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../models/photo_metadata.dart';
import '../strings.dart';

IconData categoryIcon(MetaCategory c) => switch (c) {
  MetaCategory.location => Icons.location_on_outlined,
  MetaCategory.device => Icons.smartphone,
  MetaCategory.author => Icons.person_outline,
  MetaCategory.time => Icons.schedule,
  MetaCategory.camera => Icons.camera_outlined,
  MetaCategory.other => Icons.more_horiz,
};

/// Short summary at the top of the editor: what hidden data the photo carries.
class MetadataBanner extends StatelessWidget {
  final PhotoMetadata meta;
  final VoidCallback onTap;

  const MetadataBanner({super.key, required this.meta, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final danger = meta.hasLocation;
    final bg = meta.isEmpty
        ? scheme.secondaryContainer
        : danger
            ? scheme.errorContainer
            : scheme.tertiaryContainer;
    final fg = meta.isEmpty
        ? scheme.onSecondaryContainer
        : danger
            ? scheme.onErrorContainer
            : scheme.onTertiaryContainer;
    return Material(
      color: bg,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(
                meta.isEmpty ? Icons.verified_outlined : (danger ? Icons.location_on : Icons.info_outline),
                color: fg,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  meta.isEmpty ? S.metaNone : S.metaSummary(meta),
                  style: TextStyle(color: fg),
                ),
              ),
              if (!meta.isEmpty) Icon(Icons.chevron_right, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full list of the hidden data found in the photo, grouped by category.
Future<void> showMetadataSheet(BuildContext context, PhotoMetadata meta) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(S.metaTitle, style: theme.textTheme.titleLarge),
          SizedBox(height: 4),
          Text(
            meta.isEmpty ? S.metaNoneLong : S.metaRemovedNote,
            style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          if (meta.coordinates != null) ...[
            SizedBox(height: 12),
            Card.filled(
              color: scheme.errorContainer,
              margin: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(Icons.location_on, color: scheme.onErrorContainer),
                title: Text(S.metaLocationWarn, style: TextStyle(color: scheme.onErrorContainer)),
                subtitle: Text(meta.coordinates!, style: TextStyle(color: scheme.onErrorContainer)),
              ),
            ),
          ],
          for (final c in meta.categories) ...[
            SizedBox(height: 16),
            Row(
              children: [
                Icon(categoryIcon(c), size: 20, color: scheme.primary),
                SizedBox(width: 8),
                Text(S.categoryName(c), style: theme.textTheme.titleSmall?.copyWith(color: scheme.primary)),
              ],
            ),
            for (final f in meta.inCategory(c))
              Padding(
                padding: EdgeInsets.only(left: 28, top: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: Text(f.label, style: theme.textTheme.bodyMedium)),
                    SizedBox(width: 8),
                    Expanded(
                      flex: 3,
                      child: Text(
                        f.displayValue,
                        style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  },
);

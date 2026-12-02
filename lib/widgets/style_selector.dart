import 'package:material_ui/material_ui.dart';

import '../models/redaction.dart';
import '../strings.dart';

IconData styleIcon(RedactStyle s) => switch (s) {
  RedactStyle.blur => Icons.blur_on,
  RedactStyle.pixelate => Icons.grid_on,
  RedactStyle.box => Icons.rectangle,
};

String styleLabel(RedactStyle s) => switch (s) {
  RedactStyle.blur => S.styleBlur,
  RedactStyle.pixelate => S.stylePixelate,
  RedactStyle.box => S.styleBox,
};

/// Blur / Pixelate / Black box.
class StyleSelector extends StatelessWidget {
  final RedactStyle value;
  final ValueChanged<RedactStyle> onChanged;

  const StyleSelector({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: SegmentedButton<RedactStyle>(
      segments: [
        for (final s in RedactStyle.values)
          ButtonSegment(value: s, icon: Icon(styleIcon(s)), label: Text(styleLabel(s))),
      ],
      selected: {value},
      onSelectionChanged: (v) => onChanged(v.first),
    ),
  );
}

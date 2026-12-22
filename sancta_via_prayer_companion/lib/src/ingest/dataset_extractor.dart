import 'dart:convert';
import 'dart:io';

import 'raw_prayer.dart';

export 'raw_prayer.dart';

/// Flattens the sibling `catholic_prayers` datasets into [RawPrayer]s.
class DatasetExtractor {
  static const List<String> _files = <String>[
    'prayers.json',
    'bible_prayers.json',
  ];

  static Future<List<RawPrayer>> extract(String datasetsDir) async {
    final List<RawPrayer> out = <RawPrayer>[];
    for (final String file in _files) {
      final File f = File('$datasetsDir/$file');
      if (!f.existsSync()) continue;
      final dynamic decoded = jsonDecode(f.readAsStringSync());
      if (decoded is! List) continue;
      for (final dynamic category in decoded) {
        if (category is! Map<String, dynamic>) continue;
        final String categoryName =
            (category['name'] as String?)?.trim() ?? 'Unnamed';
        final dynamic prayers = category['prayers'];
        if (prayers is! List) continue;
        for (final dynamic prayer in prayers) {
          if (prayer is! Map<String, dynamic>) continue;
          final String text = (prayer['text'] as String?) ?? '';
          if (text.trim().isEmpty) continue;
          final String cleanTitle =
              (((prayer['title'] ?? prayer['name']) as String?) ?? '')
                  .replaceAll('\u00A0', ' ');
          out.add(
            RawPrayer(
              id: (prayer['id'] as String?) ?? '',
              title: cleanTitle,
              text: text.replaceAll('\u00A0', ' '),
              sourceCategory: categoryName,
              sourceFile: file,
            ),
          );
        }
      }
    }
    return out;
  }
}

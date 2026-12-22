import 'raw_prayer.dart';

export 'raw_prayer.dart';

/// A [RawPrayer] after text-hygiene normalization, with a language tag.
class NormalizedPrayer extends RawPrayer {
  const NormalizedPrayer({
    required this.cleanText,
    required this.language,
    required super.id,
    required super.title,
    required super.text,
    required super.sourceCategory,
    required super.sourceFile,
  });

  final String cleanText;
  final String language;
}

/// Text-hygiene pipeline for dataset content.
///
/// Mirrors `catholic_prayers/extract_*.py`'s `clean()` so both the old
/// extraction scripts and this pipeline agree on the canonical rendering.
class Normalizer {
  static final RegExp _breakTag = RegExp(r'<br\s*/?>', caseSensitive: false);
  static final RegExp _blockTag = RegExp(
    r'<(/?)(div|p|h4)>',
    caseSensitive: false,
  );
  static final RegExp _anyTag = RegExp(r'<[^>]+>');
  static final RegExp _blankRuns = RegExp(r'\n{3,}');
  static final RegExp _trailingSpaces = RegExp(r'[ \t]+$', multiLine: true);
  static final RegExp _spanish = RegExp(
    r'\b(Dios|María|Señor|Santa|Madre|Jesús|oraci[óo]n|gracias)\b',
  );
  static final RegExp _french = RegExp(
    r'\b(Seigneur|Vierge|Marie|grâce|prière|Dieu|Jésus)\b',
  );

  /// Applies text hygiene to [prayer]'s text and tags the language.
  static NormalizedPrayer normalize(RawPrayer prayer) {
    String t = prayer.text
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAllMapped(_breakTag, (_) => '\n')
        .replaceAllMapped(_blockTag, (_) => '')
        .replaceAllMapped(_anyTag, (_) => '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
    // Collapse immediately repeated words ("for for" -> "for") inherited
    // from dataset copy-paste artifacts; keep case for sentence starts.
    t = t.replaceAllMapped(
      RegExp(r'\b([A-Za-z]{1,15}) \1\b'),
      (Match m) => m.group(1)!,
    );
    t = t.replaceAllMapped(_blankRuns, (_) => '\n\n');
    t = t.replaceAllMapped(_trailingSpaces, (_) => '');
    t = _reflow(t);
    t = t.trim();

    return NormalizedPrayer(
      id: prayer.id,
      title: prayer.title,
      text: prayer.text,
      sourceCategory: prayer.sourceCategory,
      sourceFile: prayer.sourceFile,
      cleanText: t,
      language: _tagLanguage(prayer.title, t),
    );
  }

  /// Soft-wraps prose lines longer than 120 characters at word boundaries.
  static String _reflow(String text, {int maxLineLength = 120}) {
    final List<String> outLines = <String>[];
    for (final String line in text.split('\n')) {
      if (line.length <= maxLineLength) {
        outLines.add(line);
        continue;
      }
      final List<String> inWords = line.split(' ');
      final StringBuffer current = StringBuffer();
      for (final String word in inWords) {
        if (current.isEmpty) {
          current.write(word);
        } else if (current.length + 1 + word.length <= maxLineLength) {
          current
            ..write(' ')
            ..write(word);
        } else {
          outLines.add(current.toString());
          current
            ..clear()
            ..write(word);
        }
        // overlong single words longer than the cap stay alone on the line
        if (word.length > maxLineLength) {
          outLines.add(current.toString());
          current.clear();
        }
      }
      if (current.isNotEmpty) outLines.add(current.toString());
    }
    return outLines.join('\n');
  }

  static String _tagLanguage(String title, String text) {
    final String sample =
        '$title ${text.length > 80 ? text.substring(0, 80) : text}';
    final int es = _spanish.allMatches(sample).length;
    final int fr = _french.allMatches(sample).length;
    if (es >= 2) return 'es';
    if (fr >= 2) return 'fr';
    return 'en';
  }
}

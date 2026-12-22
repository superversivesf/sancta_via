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
    t = t.replaceAllMapped(_blankRuns, (_) => '\n\n');
    t = t.replaceAllMapped(_trailingSpaces, (_) => '');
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

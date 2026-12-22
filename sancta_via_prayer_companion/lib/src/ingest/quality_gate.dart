import 'normalizer.dart';

/// Reasons a normalized prayer can fail the ingest quality gate.
enum GateReason {
  tooShort,
  htmlResidue,
  placeholderTitle,
  lineTooLong,
  allCapsBlock,
}

/// The outcome of [QualityGate.evaluate].
class GateResult {
  const GateResult(this.pass, this.reasons);

  final bool pass;
  final List<GateReason> reasons;
}

/// Pass/fail gate for dataset-sourced prayers before they reach the catalog.
class QualityGate {
  /// Entities the normalizer understands; any other entity is residue.
  static const Set<String> _handledEntities = <String>{
    'nbsp',
    'amp',
    'quot',
    'apos',
    'lt',
    'gt',
  };
  static final RegExp _entity = RegExp(r'&([a-zA-Z]+);');
  static final RegExp _placeholderTitle = RegExp(r'^(Prayer|Prayer N?)\s*\d+$');
  static final RegExp _letters = RegExp(r'[A-Za-z]');

  /// Evaluates [prayer] against the ingest quality gates.
  ///
  /// [allowPlaceholderTitles] exempts numbered generic titles — used for the
  /// Stations of the Cross entries, whose numbered-station titles are
  /// canonical.
  static GateResult evaluate(
    NormalizedPrayer prayer, {
    int minChars = 40,
    int maxLineLen = 120,
    bool allowPlaceholderTitles = false,
  }) {
    final List<GateReason> reasons = <GateReason>[];
    final String text = prayer.cleanText;

    if (text.trim().length < minChars) {
      reasons.add(GateReason.tooShort);
    }
    // The normalizer strips handled entities; anything left behind in the
    // raw text is unresolved markup residue and marks the entry unshippable.
    if (_entity
        .allMatches(prayer.text)
        .any((Match m) => !_handledEntities.contains(m.group(1)))) {
      reasons.add(GateReason.htmlResidue);
    }
    if (!allowPlaceholderTitles && _placeholderTitle.hasMatch(prayer.title)) {
      reasons.add(GateReason.placeholderTitle);
    }
    for (final String line in text.split('\n')) {
      if (line.length > maxLineLen) {
        reasons.add(GateReason.lineTooLong);
        break;
      }
    }
    if (_hasAllCapsBlock(text)) {
      reasons.add(GateReason.allCapsBlock);
    }

    return GateResult(reasons.isEmpty, reasons);
  }

  static bool _hasAllCapsBlock(String text, {int runLength = 4}) {
    int run = 0;
    for (final String line in text.split('\n')) {
      final String trimmed = line.trim();
      if (trimmed.length < 10) {
        run = 0;
        continue;
      }
      if (_letters.hasMatch(trimmed) &&
          trimmed == trimmed.toUpperCase() &&
          RegExp(r'[A-Z]').hasMatch(trimmed)) {
        run++;
        if (run >= runLength) return true;
      } else {
        run = 0;
      }
    }
    return false;
  }
}

import 'dart:collection';

import 'normalizer.dart';

export 'normalizer.dart';

/// One dedupe group: a canonical prayer plus its variants, and (if the entry
/// already exists in the app's metadata) the asset id it corresponds to.
class DedupeResult {
  const DedupeResult(this.canonical, this.variants, {this.existingAssetId});

  final NormalizedPrayer canonical;
  final List<NormalizedPrayer> variants;
  final String? existingAssetId;
}

/// Normalizes a prayer title for exact-match dedupe.
String dedupTitle(String s) {
  return s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .replaceAll(RegExp(r' \d+$'), '')
      .replaceAll(' prayer to ', ' ')
      .replaceAll(' prayer of ', ' ')
      .replaceAll(' prayer for ', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Groups near-duplicate prayers so the catalog never lists the same prayer
/// twice under variant titles.
class Deduper {
  /// Body-similarity threshold: two prayers whose body shingles intersect at
  /// Jaccard ≥ 0.75 are variants of one prayer.
  static const double jaccardThreshold = 0.75;

  static List<DedupeResult> dedupe(
    List<NormalizedPrayer> prayers,
    Map<String, String> existingTitlesNormalized,
  ) {
    final List<NormalizedPrayer> sorted = List<NormalizedPrayer>.of(prayers)
      ..sort((a, b) => b.cleanText.length.compareTo(a.cleanText.length));

    final Map<String, Set<String>> words = <String, Set<String>>{
      for (final NormalizedPrayer p in sorted) p.id: _wordSet(p.cleanText),
    };

    // Single-linkage union-find: pairs that match merge into one cluster.
    final List<int> parent = List<int>.generate(sorted.length, (int i) => i);
    int find(int x) {
      while (parent[x] != x) {
        parent[x] = parent[parent[x]];
        x = parent[x];
      }
      return x;
    }

    void union(int a, int b) {
      final int ra = find(a);
      final int rb = find(b);
      if (ra != rb) {
        parent[rb] = ra;
      }
    }

    for (int i = 0; i < sorted.length; i++) {
      for (int j = i + 1; j < sorted.length; j++) {
        if (_areVariants(sorted[i], sorted[j], words)) {
          union(i, j);
        }
      }
    }

    final Map<int, List<NormalizedPrayer>> clusters =
        <int, List<NormalizedPrayer>>{};
    for (int i = 0; i < sorted.length; i++) {
      clusters.putIfAbsent(find(i), () => <NormalizedPrayer>[]).add(sorted[i]);
    }

    final LinkedHashMap<String, DedupeResult> out =
        LinkedHashMap<String, DedupeResult>();
    for (final List<NormalizedPrayer> members in clusters.values) {
      // members[0] is the longest-clean member of the cluster (sorted above).
      final NormalizedPrayer canonical = members.first;
      final String? existing = _matchExisting(
        dedupTitle(canonical.title),
        existingTitlesNormalized,
      );
      // Also check any variant title against the existing catalog.
      String? existingForVariant = existing;
      for (final NormalizedPrayer m in members.skip(1)) {
        existingForVariant ??= _matchExisting(
          dedupTitle(m.title),
          existingTitlesNormalized,
        );
      }
      out[dedupTitle(canonical.title)] = DedupeResult(
        canonical,
        members.skip(1).toList(),
        existingAssetId: existingForVariant,
      );
    }
    return out.values.toList();
  }

  /// Whether [a] and [b] are variants of one prayer: exact/contained title
  /// match, or body word-overlap above threshold or containment.
  static bool _areVariants(
    NormalizedPrayer a,
    NormalizedPrayer b,
    Map<String, Set<String>> words,
  ) {
    final String ta = dedupTitle(a.title);
    final String tb = dedupTitle(b.title);
    if (ta == tb) return true;
    final bool titleContained =
        ta.isNotEmpty && tb.isNotEmpty && (ta.contains(tb) || tb.contains(ta));
    final bool bodiesSimilar =
        _jaccard(words[a.id]!, words[b.id]!) >= jaccardThreshold ||
        _containsWords(words[a.id]!, words[b.id]!);
    return (titleContained && bodiesSimilar) || bodiesSimilar;
  }

  /// Matches against the app's existing catalog: exact title match first,
  /// then containment (handles parenthetical suffixes like "(Salve Regina)").
  static String? _matchExisting(
    String normalizedTitle,
    Map<String, String> existingTitlesNormalized,
  ) {
    if (existingTitlesNormalized.isEmpty) return null;
    final String exact = existingTitlesNormalized[normalizedTitle] ?? '';
    if (exact.isNotEmpty) return exact;
    for (final MapEntry<String, String> e in existingTitlesNormalized.entries) {
      if (normalizedTitle.isEmpty) continue;
      if (e.key.contains(normalizedTitle) || normalizedTitle.contains(e.key)) {
        return e.value;
      }
    }
    return null;
  }

  /// Word set of a text (lowercased, punctuation-stripped, deduplicated).
  static Set<String> _wordSet(String text) {
    final Set<String> out = <String>{};
    for (final String w in dedupTitle(text).split(' ')) {
      if (w.length > 2) out.add(w);
    }
    return out;
  }

  /// Whether one word set is a subset of the other (one body is the
  /// other's text plus an addendum).
  static bool _containsWords(Set<String> a, Set<String> b) {
    if (a.isEmpty || b.isEmpty) return false;
    return a.every(b.contains) || b.every(a.contains);
  }

  static double _jaccard(Set<String> a, Set<String> b) {
    if (a.isEmpty || b.isEmpty) return 0;
    final int inter = a.where(b.contains).length;
    return inter / (a.length + b.length - inter);
  }
}

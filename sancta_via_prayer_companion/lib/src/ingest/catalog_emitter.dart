import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

import 'dataset_extractor.dart';
import 'deduper.dart';
import 'orphan_adoption.dart';
import 'quality_gate.dart';

/// Renders a curation manifest into asset JSONs + the full metadata index.
///
/// The pipeline owns `prayers_metadata.json` from wave 1 onward: the emitter
/// reads the existing index, preserves existing entries verbatim (applying
/// only `categoryAdd` edits), adopts orphaned assets into the index, emits
/// one asset JSON per manifest inclusion, and rewrites the index. Running
/// twice with the same manifest and [generatedAt] produces identical bytes.
class CatalogEmitter {
  /// Allowed category slugs (≤14): the 8 existing + the 5 new wave-1 slugs.
  static const Set<String> kAllowedCategories = <String>{
    'essential',
    'morning',
    'evening',
    'mass',
    'marian',
    'saints',
    'confession',
    'litany',
    'liturgical',
    'stations',
    'purgatory',
    'family',
    'mercy',
    'eucharistic',
  };

  static Future<void> emitWave({
    required Directory assetsDir,
    required File manifest,
    required File metadataFile,
    required String generatedAt,
    Directory? datasetDir,
  }) async {
    final dynamic loaded = loadYaml(manifest.readAsStringSync());
    final Map<dynamic, dynamic> doc = loaded as Map<dynamic, dynamic>;
    final Map<dynamic, dynamic> meta = (doc['meta'] as Map<dynamic, dynamic>)
        .cast<dynamic, dynamic>();
    final String metaVersion = (meta['version'] ?? '2.0.0').toString();

    final Map<String, dynamic> metadata =
        jsonDecode(metadataFile.readAsStringSync()) as Map<String, dynamic>;
    final List<dynamic> prayers = List<dynamic>.of(
      metadata['prayers'] as List<dynamic>,
    );
    final List<dynamic> groups = List<dynamic>.of(
      metadata['categoryGroups'] as List<dynamic>,
    );
    final List<dynamic> categories = List<dynamic>.of(
      metadata['categories'] as List<dynamic>,
    );

    // --- Load dataset content -------------------------------------------
    final String datasetDirPath =
        datasetDir?.path ??
        (meta['datasetDir'] as String? ?? '../catholic_prayers');
    // relative datasetDir is anchored to the manifest's directory
    final Directory datasetResolved = Directory(datasetDirPath).existsSync()
        ? Directory(datasetDirPath)
        : Directory('${manifest.parent.path}/$datasetDirPath');
    final Map<String, List<RawPrayer>> byTitle = <String, List<RawPrayer>>{};
    if (datasetResolved.existsSync()) {
      for (final RawPrayer p in await DatasetExtractor.extract(
        datasetResolved.path,
      )) {
        byTitle.putIfAbsent(dedupTitle(p.title), () => <RawPrayer>[]).add(p);
      }
    }

    // --- Orphan adoption -------------------------------------------------
    final Set<String> indexedFileNames = <String>{
      for (final dynamic p in prayers)
        (p as Map<String, dynamic>)['fileName'] as String,
    };
    for (final String fileName in OrphanAdoption.kOrphanAssets) {
      final File assetFile = File('${assetsDir.path}/$fileName');
      if (!assetFile.existsSync() || indexedFileNames.contains(fileName)) {
        continue;
      }
      final Map<String, dynamic> asset =
          jsonDecode(assetFile.readAsStringSync()) as Map<String, dynamic>;
      prayers.add(<String, dynamic>{
        'id': asset['id'] as String,
        'title': asset['title'] as String,
        'description': asset['description'] as String?, // orphans are curated
        'tags': asset['tags'],
        'categories': OrphanAdoption.categoriesFor(fileName),
        'fileName': fileName,
        'isLiturgical': (asset['isLiturgical'] as bool?) ?? false,
        'liturgicalPriority': (asset['liturgicalPriority'] as int?) ?? 7,
        'liturgicalSeason': asset['liturgicalSeason'],
        'provenance': 'traditional', // adopted orphans are the curated canon
      });
    }

    // --- New inclusions ----------------------------------------------------
    final YamlList inclusions = doc['include'] as YamlList? ?? YamlList();
    for (final YamlMap inc in inclusions) {
      final String id = inc['id'] as String;
      final Map<String, dynamic> already = prayers
          .cast<Map<String, dynamic>>()
          .firstWhere(
            (Map<String, dynamic> p) => p['fileName'] == '$id.json',
            orElse: () => <String, dynamic>{},
          );
      if (already.isNotEmpty) {
        // Already emitted in a previous run: refresh the editorial fields
        // (manifest corrections propagate) without duplicating the entry.
        already['title'] = inc['title'] as String;
        already['description'] = inc['description'] as String;
        already['tags'] = _toStringList(inc['tags']);
        already['categories'] = _toStringList(inc['categories']);
        continue;
      }
      final String sourceCategory = inc['sourceCategory'] as String;
      final String sourceTitle = inc['sourceTitle'] as String;
      final String sourceKey = dedupTitle(sourceTitle);
      List<RawPrayer>? matches = byTitle[sourceKey]
          ?.where((RawPrayer p) => p.sourceCategory == sourceCategory)
          .toList();
      if (matches == null || matches.isEmpty) {
        // Never silently substitute: an entry whose category pair misses is
        // either punctuated differently under the SAME title (resolvable via
        // the normalized title, which byTitle already keys on — meaning it
        // lives in a DIFFERENT source category) or genuinely missing.
        final List<RawPrayer>? anyCategory = byTitle[sourceKey]?.toList();
        if (anyCategory != null && anyCategory.isNotEmpty) {
          // Different source category + same key: the manifest's category
          // bookkeeping was wrong. Resolve ONLY on an exact raw-title match
          // (NBSP-folded) — never silently substitute a different prayer.
          matches = anyCategory
              .where(
                (RawPrayer p) =>
                    p.title.replaceAll('\u00A0', ' ').trim() == sourceTitle,
              )
              .toList();
          if (matches.length > 1) {
            throw StateError(
              'Ambiguous manifest source after fallback: "$sourceTitle"',
            );
          }
          if (matches.isEmpty) {
            throw StateError(
              'Manifest source "$sourceTitle" exists across categories but '
              'under a different raw title; fix sourceTitle in the manifest',
            );
          }
        }
      }
      if (matches == null || matches.isEmpty) {
        throw StateError(
          'Manifest references missing source prayer: "$sourceTitle"',
        );
      }
      if (matches.length > 1) {
        matches.sort(
          (RawPrayer a, RawPrayer b) => b.text.length.compareTo(a.text.length),
        );
      }
      final RawPrayer source = matches.first;
      final NormalizedPrayer normalized = Normalizer.normalize(source);
      final GateResult gate = QualityGate.evaluate(
        normalized,
        allowPlaceholderTitles: inc['allowPlaceholderTitle'] == true,
      );
      if (!gate.pass) {
        throw StateError(
          'Inclusion ${inc['id']} failed the quality gate: ${gate.reasons}',
        );
      }

      final Map<String, dynamic> asset = <String, dynamic>{
        'id': id,
        'title': inc['title'] as String,
        'text': normalized.cleanText,
        'categories': _toStringList(inc['categories']),
        'description': inc['description'] as String,
        'tags': _toStringList(inc['tags']),
        'isLiturgical': false,
        'liturgicalPriority': (inc['liturgicalPriority'] as int?) ?? 7,
        'liturgicalSeason': null,
        'timeOfDay': 'anytime',
      };
      asset['provenance'] = inc['provenance'].toString();
      if (inc['attribution'] != null) {
        asset['attribution'] = inc['attribution'].toString();
      }
      if (inc['notes'] != null) asset['notes'] = inc['notes'].toString();
      if (inc['latin'] != null) {
        final String latin = (inc['latin'] as String).trim();
        if (latin.isEmpty) {
          throw StateError('Latin block empty for $id');
        }
        // Review Focus 5: the Latin must structurally match the English —
        // line-count drift beyond ±2 means a mismatched or garbled block.
        final int englishLines = normalized.cleanText.split('\n').length;
        final int latinLines = latin.split('\n').length;
        if ((latinLines - englishLines).abs() > 2) {
          throw StateError(
            'Latin block for $id differs structurally from the canonical '
            'text: $latinLines lines vs $englishLines',
          );
        }
        asset['translation'] = <String, String>{'latin': latin};
      }
      if (inc['stationNumber'] != null) {
        asset['stationNumber'] = inc['stationNumber'];
      }
      File('${assetsDir.path}/$id.json').writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(asset)}\n',
      );

      prayers.add(<String, dynamic>{
        'id': id,
        'title': inc['title'] as String,
        'description': inc['description'] as String,
        'tags': _toStringList(inc['tags']),
        'categories': _toStringList(inc['categories']),
        'fileName': '$id.json',
        'isLiturgical': false,
        'liturgicalPriority': (inc['liturgicalPriority'] as int?) ?? 7,
        'liturgicalSeason': null,
        'provenance': inc['provenance'].toString(),
      });
    }

    // --- categoryAdd edits ----------------------------------------------
    final YamlList categoryAdds = doc['categoryAdd'] as YamlList? ?? YamlList();
    for (final YamlMap add in categoryAdds) {
      final String id = add['id'] as String;
      final List<String> additions = _toStringList(add['addCategories']);
      _applyCategoryAdd(
        prayers.cast<Map<String, dynamic>>(),
        assetsDir,
        id,
        additions,
      );
    }

    // --- category/group model ---------------------------------------------
    final Map<String, List<String>> newGroups = <String, List<String>>{
      'stations': <String>['The Way of the Cross', 'cross'],
      'family': <String>['Family & Home', 'home'],
      'mercy': <String>['Divine Mercy', 'favorite_border'],
    };
    final Map<String, String> categoryToGroup = <String, String>{
      'stations': 'stations',
      'family': 'family',
      'purgatory': 'mercy',
      'mercy': 'mercy',
      'eucharistic': 'liturgical',
    };
    final Set<String> groupIds = <String>{
      for (final Map<String, dynamic> g in groups.cast<Map<String, dynamic>>())
        g['id'] as String,
    };
    int nextOrder = groups.length + 1;
    for (final MapEntry<String, List<String>> g in newGroups.entries) {
      if (groupIds.contains(g.key)) {
        // refresh title/description/icon on re-emit (icons drift like entries)
        for (final Map<String, dynamic> g2
            in groups.cast<Map<String, dynamic>>()) {
          if (g2['id'] == g.key) {
            g2['title'] = newGroups[g.key]![0];
            g2['description'] = newGroups[g.key]![0];
            g2['icon'] = newGroups[g.key]![1];
          }
        }
        continue;
      }
      groups.add(<String, dynamic>{
        'id': g.key,
        'title': newGroups[g.key]![0],
        'description': newGroups[g.key]![0],
        'icon': newGroups[g.key]![1],
        'order': nextOrder++,
      });
      groupIds.add(g.key);
    }

    final Set<String> categoryIds = <String>{
      for (final Map<String, dynamic> c
          in categories.cast<Map<String, dynamic>>())
        c['id'] as String,
    };
    for (final String slug in kAllowedCategories.skip(8)) {
      if (categoryIds.contains(slug)) continue;
      final String groupId = categoryToGroup[slug] ?? 'essential';
      final String resolved = groupIds.contains(groupId)
          ? (groups.cast<Map<String, dynamic>>().firstWhere(
                  (Map<String, dynamic> x) => x['id'] == groupId,
                )['id']
                as String)
          : 'essential';
      categories.add(<String, dynamic>{
        'id': slug,
        'title': _slugTitle(slug),
        'description': _slugTitle(slug),
        'groupId': resolved,
      });
      categoryIds.add(slug);
    }

    metadata
      ..['categoryGroups'] = groups
      ..['categories'] = categories
      ..['generatedAt'] = generatedAt
      ..['version'] = metaVersion
      ..['prayers'] = prayers;

    metadataFile.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(metadata)}\n',
    );
  }

  /// Adds [additions] to the indexed entry and asset file for prayer [id].
  static void _applyCategoryAdd(
    Iterable<Map<String, dynamic>> prayers,
    Directory assetsDir,
    String id,
    List<String> additions,
  ) {
    for (final Map<String, dynamic> entry in prayers) {
      if (entry['id'] != id) continue;
      final List<String> cats = (entry['categories'] as List)
          .cast<String>()
          .toList();
      for (final String c in additions) {
        if (!cats.contains(c)) cats.add(c);
      }
      entry['categories'] = cats;
      final String? fileName = entry['fileName'] as String?;
      if (fileName == null) continue;
      final File assetFile = File('${assetsDir.path}/$fileName');
      if (!assetFile.existsSync()) continue;
      final Map<String, dynamic> asset =
          jsonDecode(assetFile.readAsStringSync()) as Map<String, dynamic>;
      final List<String> assetCats = (asset['categories'] as List)
          .cast<String>()
          .toList();
      for (final String c in additions) {
        if (!assetCats.contains(c)) assetCats.add(c);
      }
      asset['categories'] = assetCats;
      assetFile.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(asset)}\n',
      );
    }
  }

  static List<String> _toStringList(dynamic list) =>
      (list as List).map((dynamic x) => x.toString()).toList();

  static String _slugTitle(String slug) => slug
      .split('_')
      .map((String w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');
}

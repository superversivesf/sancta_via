import 'dart:io';

import 'dart:convert';

import 'package:yaml/yaml.dart';

import 'package:prayer_companion/src/ingest/catalog_emitter.dart';
import 'package:prayer_companion/src/ingest/deduper.dart';
import 'package:prayer_companion/src/ingest/dataset_extractor.dart';
import 'package:prayer_companion/src/ingest/orphan_adoption.dart';

/// CLI for the prayer ingest pipeline.
///
///   dart run bin/prayer_ingest.dart review           # wave report to stdout
///   dart run bin/prayer_ingest.dart emit             # render wave into assets
///   dart run bin/prayer_ingest.dart orphans          # audit orphan prints
///
/// Paths are relative to the repo root unless overridden:
///   --repo-root DIR     (default: ../../.. from bin/, i.e. repo root)
///   --datasets DIR      (default: REPO_ROOT/../catholic_prayers)
Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln(
      'Usage: dart run bin/prayer_ingest.dart <review|emit|orphans>',
    );
    exit(64);
  }
  final String command = args.first;
  // Anchor on the script itself: `dart run` sets cwd to the workspace
  // root, not this package's directory.
  final Directory scriptDir = Directory.fromUri(Platform.script.resolve('.'));
  final Directory packageRoot = scriptDir.parent;
  final Directory repoRoot = _argValue(args, '--repo-root') != null
      ? Directory(_argValue(args, '--repo-root')!)
      : packageRoot.parent;
  final Directory assetsDir = Directory(
    '${repoRoot.path}/sancta_via_prayer_companion/assets/prayers',
  );
  final File metadataFile = File('${assetsDir.path}/prayers_metadata.json');
  final File manifestFile = File(
    '${repoRoot.path}/sancta_via_prayer_companion/tool/prayer_curation'
    '/wave1_manifest.yaml',
  );
  final Directory datasets = Directory(
    _argValue(args, '--datasets') ?? '${repoRoot.path}/../catholic_prayers',
  );

  switch (command) {
    case 'emit':
      await CatalogEmitter.emitWave(
        assetsDir: assetsDir,
        manifest: manifestFile,
        metadataFile: metadataFile,
        generatedAt: DateTime.now().toUtc().toIso8601String(),
        datasetDir: datasets,
      );
      stdout.writeln('emit: done (${assetsDir.path})');
    case 'review':
      await _review(assetsDir, metadataFile, manifestFile, datasets);
    case 'orphans':
      _orphans(assetsDir, metadataFile);
    default:
      stderr.writeln('Unknown command: $command');
      exit(64);
  }
}

String? _argValue(List<String> args, String flag) {
  final int i = args.indexOf(flag);
  if (i < 0 || i + 1 >= args.length) return null;
  return args[i + 1];
}

Future<void> _review(
  Directory assetsDir,
  File metadataFile,
  File manifestFile,
  Directory datasets,
) async {
  final dynamic doc = loadYaml(manifestFile.readAsStringSync());
  final Map<dynamic, dynamic> manifest = doc as Map<dynamic, dynamic>;
  stdout.writeln('# Wave-1 prayer review document');
  stdout.writeln('');
  final Map<String, List<RawPrayer>> byTitle = <String, List<RawPrayer>>{};
  for (final RawPrayer p in await DatasetExtractor.extract(datasets.path)) {
    byTitle.putIfAbsent(dedupTitle(p.title), () => <RawPrayer>[]).add(p);
  }

  for (final YamlMap inc in (manifest['include'] as YamlList? ?? YamlList())) {
    final String sourceKey = dedupTitle(inc['sourceTitle'] as String);
    List<RawPrayer>? matches = byTitle[sourceKey]
        ?.where((RawPrayer p) => p.sourceCategory == inc['sourceCategory'])
        .toList();
    if (matches == null || matches.isEmpty) {
      // Match the emitter's category fallback so previews are non-empty.
      matches = byTitle[sourceKey]?.toList();
    }
    final NormalizedPrayer n = matches == null || matches.isEmpty
        ? Normalizer.normalize(
            const RawPrayer(
              id: 'missing',
              title: 'missing',
              text: '',
              sourceCategory: '',
              sourceFile: '',
            ),
          )
        : Normalizer.normalize(matches.first);
    stdout.writeln('## ${inc['title']} (${inc['id']})');
    stdout.writeln(
      '  provenance: ${inc['provenance']}  categories: ${inc['categories']}  language: ${n.language}',
    );
    if (inc['attribution'] != null) {
      stdout.writeln('  attribution: ${inc['attribution']}');
    }
    stdout.writeln(
      '  text: ${n.cleanText.length > 200 ? n.cleanText.substring(0, 200) : n.cleanText}',
    );
    stdout.writeln('');
  }
  final YamlList excludes = manifest['exclude'] as YamlList? ?? YamlList();
  stdout.writeln('## Exclusions');
  for (final YamlMap e in excludes) {
    stdout.writeln('- ${e['reason']}');
  }
}

void _orphans(Directory assetsDir, File metadataFile) {
  final Map<String, dynamic> metadata =
      jsonDecode(metadataFile.readAsStringSync()) as Map<String, dynamic>;
  final Set<String> indexed = <String>{
    for (final dynamic p in metadata['prayers'] as List<dynamic>)
      ((p as Map<String, dynamic>)['fileName'] as String),
  };
  for (final String fileName in OrphanAdoption.kOrphanAssets) {
    final bool indexedAlready = indexed.contains(fileName);
    final bool exists = File('${assetsDir.path}/$fileName').existsSync();
    stdout.writeln(
      '$fileName exists=$exists indexed=$indexedAlready '
      'categories=${OrphanAdoption.categoriesFor(fileName)}',
    );
  }
}

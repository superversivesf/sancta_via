/// The twelve orphaned assets found in the 2026-12-22 audit: present on disk
/// but absent from `prayers_metadata.json`. Wave 1 adopts them into the
/// index.
class OrphanAdoption {
  const OrphanAdoption._();

  static const List<String> kOrphanAssets = <String>[
    'blessed_trinity_morning.json',
    'confiteor.json',
    'jesus_mary_joseph.json',
    'magnificat.json',
    'my_god_i_believe.json',
    'o_mary_conceived_without_sin.json',
    'prayer_to_st_joseph_purity.json',
    'sacred_heart_consecration.json',
    'second_fatima_prayer.json',
    'st_andrew_novena.json',
    'te_deum.json',
    'third_fatima_prayer.json',
  ];

  /// Category remapping: orphan assets carry free-form category strings from
  /// before the curated slug set existed; these map onto the ≤14 slugs.
  static const Map<String, List<String>> kCategories = <String, List<String>>{
    'blessed_trinity_morning.json': <String>['essential'],
    'confiteor.json': <String>['confession', 'liturgical'],
    'jesus_mary_joseph.json': <String>['family'],
    'magnificat.json': <String>['marian'],
    'my_god_i_believe.json': <String>['essential'],
    'o_mary_conceived_without_sin.json': <String>['marian'],
    'prayer_to_st_joseph_purity.json': <String>['saints'],
    'sacred_heart_consecration.json': <String>['eucharistic', 'mercy'],
    'second_fatima_prayer.json': <String>['marian'],
    'st_andrew_novena.json': <String>['marian'],
    'te_deum.json': <String>['liturgical'],
    'third_fatima_prayer.json': <String>['marian'],
  };

  /// The curated categories for [fileName]; empty if not an orphan.
  static List<String> categoriesFor(String fileName) {
    return List<String>.of(kCategories[fileName] ?? const <String>[]);
  }
}

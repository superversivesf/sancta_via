/// A prayer entry in raw (dataset) form, before normalization.
class RawPrayer {
  const RawPrayer({
    required this.id,
    required this.title,
    required this.text,
    required this.sourceCategory,
    required this.sourceFile,
  });

  final String id;
  final String title;
  final String text;
  final String sourceCategory;
  final String sourceFile;
}

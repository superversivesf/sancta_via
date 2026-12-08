import 'package:bible_data/bible_data.dart';

/// Maximum number of simultaneous reading plans allowed
const int maxSimultaneousPlans = 5;

/// The canonical display name used by [BookCollection] and the chapter catalog.
///
/// Older plans may have persisted the Vulgate-style `Song of Songs` label (and
/// Roman-numeral book prefixes). Normalizing on load keeps their progress and
/// chapter-count snapshots on the same keys as newly created plans.
String _canonicalBookName(String raw) {
  final String display = BookNameNormalizer.toDisplayFormat(raw);
  return display == 'Song of Songs' ? 'Song of Solomon' : display;
}

enum BookCollection {
  wholeBible,
  newTestament,
  oldTestament,
  gospels,
  paulineEpistles,
  pastoralEpistles,
  generalEpistles,
  psalmsProverbs,
  majorProphets,
  minorProphets,
  wisdom,
  history;

  String get displayName {
    switch (this) {
      case BookCollection.wholeBible:
        return 'Whole Bible';
      case BookCollection.newTestament:
        return 'New Testament';
      case BookCollection.oldTestament:
        return 'Old Testament';
      case BookCollection.gospels:
        return 'Gospels';
      case BookCollection.paulineEpistles:
        return 'Pauline Epistles';
      case BookCollection.pastoralEpistles:
        return 'Pastoral Epistles';
      case BookCollection.generalEpistles:
        return 'General Epistles';
      case BookCollection.psalmsProverbs:
        return 'Psalms & Proverbs';
      case BookCollection.majorProphets:
        return 'Major Prophets';
      case BookCollection.minorProphets:
        return 'Minor Prophets';
      case BookCollection.wisdom:
        return 'Wisdom Books';
      case BookCollection.history:
        return 'Historical Books';
    }
  }

  String get description {
    switch (this) {
      case BookCollection.wholeBible:
        return 'Read through the entire Bible from Genesis to Revelation of John';
      case BookCollection.newTestament:
        return 'Focus on the New Testament books (Matthew to Revelation of John)';
      case BookCollection.oldTestament:
        return 'Focus on the Old Testament books (Genesis to Malachi)';
      case BookCollection.gospels:
        return 'Read the four Gospels: Matthew, Mark, Luke, and John';
      case BookCollection.paulineEpistles:
        return 'Paul\'s letters: Romans through Philemon';
      case BookCollection.pastoralEpistles:
        return 'Paul\'s letters to pastors: 1 Timothy, 2 Timothy, and Titus';
      case BookCollection.generalEpistles:
        return 'Non-Pauline letters: Hebrews, James, Peter, John, and Jude';
      case BookCollection.psalmsProverbs:
        return 'Devotional reading through Psalms and Proverbs';
      case BookCollection.majorProphets:
        return 'Isaiah, Jeremiah, Lamentations, Ezekiel, and Daniel';
      case BookCollection.minorProphets:
        return 'The twelve minor prophets: Hosea through Malachi';
      case BookCollection.wisdom:
        return 'Job, Psalms, Proverbs, Ecclesiastes, and Song of Solomon';
      case BookCollection.history:
        return 'Historical books from Joshua through Esther';
    }
  }

  List<String> get bookNames {
    switch (this) {
      case BookCollection.wholeBible:
        return [
          // Old Testament (Catholic Canon with Deuterocanonical Books)
          'Genesis', 'Exodus', 'Leviticus', 'Numbers', 'Deuteronomy',
          'Joshua',
          'Judges',
          'Ruth',
          '1 Samuel',
          '2 Samuel',
          '1 Kings',
          '2 Kings',
          '1 Chronicles',
          '2 Chronicles',
          'Ezra',
          'Nehemiah',
          'Tobit',
          'Judith',
          'Esther',
          '1 Maccabees', '2 Maccabees',
          'Job',
          'Psalms',
          'Proverbs',
          'Ecclesiastes',
          'Song of Solomon',
          'Wisdom',
          'Sirach',
          'Isaiah', 'Jeremiah', 'Lamentations', 'Baruch', 'Ezekiel', 'Daniel',
          'Hosea', 'Joel', 'Amos', 'Obadiah', 'Jonah', 'Micah', 'Nahum',
          'Habakkuk', 'Zephaniah', 'Haggai', 'Zechariah', 'Malachi',
          // New Testament
          'Matthew', 'Mark', 'Luke', 'John',
          'Acts', 'Romans', '1 Corinthians', '2 Corinthians', 'Galatians',
          'Ephesians',
          'Philippians',
          'Colossians',
          '1 Thessalonians',
          '2 Thessalonians',
          '1 Timothy', '2 Timothy', 'Titus', 'Philemon', 'Hebrews',
          'James',
          '1 Peter',
          '2 Peter',
          '1 John',
          '2 John',
          '3 John',
          'Jude',
          'Revelation of John',
        ];
      case BookCollection.newTestament:
        return [
          'Matthew',
          'Mark',
          'Luke',
          'John',
          'Acts',
          'Romans',
          '1 Corinthians',
          '2 Corinthians',
          'Galatians',
          'Ephesians',
          'Philippians',
          'Colossians',
          '1 Thessalonians',
          '2 Thessalonians',
          '1 Timothy',
          '2 Timothy',
          'Titus',
          'Philemon',
          'Hebrews',
          'James',
          '1 Peter',
          '2 Peter',
          '1 John',
          '2 John',
          '3 John',
          'Jude',
          'Revelation of John',
        ];
      case BookCollection.oldTestament:
        return [
          // Catholic Old Testament (including Deuterocanonical Books)
          'Genesis', 'Exodus', 'Leviticus', 'Numbers', 'Deuteronomy',
          'Joshua',
          'Judges',
          'Ruth',
          '1 Samuel',
          '2 Samuel',
          '1 Kings',
          '2 Kings',
          '1 Chronicles',
          '2 Chronicles',
          'Ezra',
          'Nehemiah',
          'Tobit',
          'Judith',
          'Esther',
          '1 Maccabees', '2 Maccabees',
          'Job',
          'Psalms',
          'Proverbs',
          'Ecclesiastes',
          'Song of Solomon',
          'Wisdom',
          'Sirach',
          'Isaiah', 'Jeremiah', 'Lamentations', 'Baruch', 'Ezekiel', 'Daniel',
          'Hosea', 'Joel', 'Amos', 'Obadiah', 'Jonah', 'Micah', 'Nahum',
          'Habakkuk', 'Zephaniah', 'Haggai', 'Zechariah', 'Malachi',
        ];
      case BookCollection.gospels:
        return ['Matthew', 'Mark', 'Luke', 'John'];
      case BookCollection.paulineEpistles:
        return [
          'Romans',
          '1 Corinthians',
          '2 Corinthians',
          'Galatians',
          'Ephesians',
          'Philippians',
          'Colossians',
          '1 Thessalonians',
          '2 Thessalonians',
          '1 Timothy',
          '2 Timothy',
          'Titus',
          'Philemon',
        ];
      case BookCollection.pastoralEpistles:
        return ['1 Timothy', '2 Timothy', 'Titus'];
      case BookCollection.generalEpistles:
        return [
          'Hebrews',
          'James',
          '1 Peter',
          '2 Peter',
          '1 John',
          '2 John',
          '3 John',
          'Jude',
        ];
      case BookCollection.psalmsProverbs:
        return ['Psalms', 'Proverbs'];
      case BookCollection.majorProphets:
        return [
          // Catholic Major Prophets (including Deuterocanonical Books)
          'Isaiah', 'Jeremiah', 'Lamentations', 'Baruch', 'Ezekiel', 'Daniel',
        ];
      case BookCollection.minorProphets:
        return [
          'Hosea',
          'Joel',
          'Amos',
          'Obadiah',
          'Jonah',
          'Micah',
          'Nahum',
          'Habakkuk',
          'Zephaniah',
          'Haggai',
          'Zechariah',
          'Malachi',
        ];
      case BookCollection.wisdom:
        return [
          // Catholic Wisdom Books (including Deuterocanonical Books)
          'Job',
          'Psalms',
          'Proverbs',
          'Ecclesiastes',
          'Song of Solomon',
          'Wisdom',
          'Sirach',
        ];
      case BookCollection.history:
        return [
          // Catholic Historical Books (including Deuterocanonical Books)
          'Joshua',
          'Judges',
          'Ruth',
          '1 Samuel',
          '2 Samuel',
          '1 Kings',
          '2 Kings',
          '1 Chronicles',
          '2 Chronicles',
          'Ezra',
          'Nehemiah',
          'Tobit',
          'Judith',
          'Esther',
          '1 Maccabees', '2 Maccabees',
        ];
    }
  }
}

class ReadingProgress {
  final String currentBook;
  final int currentChapter;
  final int bookIndex;
  final List<String> books;
  final bool isCompleted;
  final DateTime? lastReadDate;

  /// Canonical book name → chapter count captured when the plan was created.
  /// Persisting the snapshot keeps progress stable if the app later changes
  /// its bundled Bible data.
  final Map<String, int> chapterCounts;

  const ReadingProgress({
    required this.currentBook,
    required this.currentChapter,
    required this.bookIndex,
    required this.books,
    this.isCompleted = false,
    this.lastReadDate,
    this.chapterCounts = const <String, int>{},
  });

  factory ReadingProgress.start(
    BookCollection collection, {
    Map<String, int>? chapterCounts,
  }) {
    final books = collection.bookNames;
    return ReadingProgress(
      currentBook: books.first,
      currentChapter: 1,
      bookIndex: 0,
      books: books,
      isCompleted: false,
      lastReadDate: null,
      // Leave the snapshot empty unless the caller supplied one. The manager
      // stamps the user's selected translation when it creates the plan; a
      // non-empty default here would make every translation look like CPDV.
      chapterCounts: chapterCounts ?? const <String, int>{},
    );
  }

  ReadingProgress copyWith({
    String? currentBook,
    int? currentChapter,
    int? bookIndex,
    List<String>? books,
    bool? isCompleted,
    DateTime? lastReadDate,
    Map<String, int>? chapterCounts,
  }) {
    return ReadingProgress(
      currentBook: currentBook ?? this.currentBook,
      currentChapter: currentChapter ?? this.currentChapter,
      bookIndex: bookIndex ?? this.bookIndex,
      books: books ?? this.books,
      isCompleted: isCompleted ?? this.isCompleted,
      lastReadDate: lastReadDate ?? this.lastReadDate,
      chapterCounts: chapterCounts ?? this.chapterCounts,
    );
  }

  String get nextChapterText {
    return '$currentBook $currentChapter';
  }

  String get nextChapterShortText {
    final metadata = BibleBookMapping.getByName(currentBook);
    final bookName = metadata?.abbreviation ?? currentBook;
    return '$bookName $currentChapter';
  }

  Map<String, dynamic> toJson() {
    return {
      'currentBook': currentBook,
      'currentChapter': currentChapter,
      'bookIndex': bookIndex,
      'books': books,
      'isCompleted': isCompleted,
      'lastReadDate': lastReadDate?.toIso8601String(),
      'chapterCounts': chapterCounts,
    };
  }

  factory ReadingProgress.fromJson(Map<String, dynamic> json) {
    final rawCounts = json['chapterCounts'];
    final chapterCounts = rawCounts is Map
        ? <String, int>{
            for (final entry in rawCounts.entries)
              _canonicalBookName(entry.key as String): entry.value as int,
          }
        : BibleChapterCatalog.forTranslation(BibleTranslation.cpdv);

    return ReadingProgress(
      currentBook: _canonicalBookName(json['currentBook'] as String),
      currentChapter: json['currentChapter'],
      bookIndex: json['bookIndex'],
      books: <String>[
        for (final book in List<String>.from(json['books']))
          _canonicalBookName(book),
      ],
      isCompleted: json['isCompleted'] ?? false,
      lastReadDate: json['lastReadDate'] != null
          ? DateTime.parse(json['lastReadDate'])
          : null,
      chapterCounts: chapterCounts,
    );
  }
}

class ReadingPlan {
  final String id;
  final String name;
  final BookCollection collection;
  final ReadingProgress progress;
  final DateTime createdAt;
  final DateTime? completedAt;
  final bool isActive;

  const ReadingPlan({
    required this.id,
    required this.name,
    required this.collection,
    required this.progress,
    required this.createdAt,
    this.completedAt,
    this.isActive = true,
  });

  ReadingPlan copyWith({
    String? id,
    String? name,
    BookCollection? collection,
    ReadingProgress? progress,
    DateTime? createdAt,
    DateTime? completedAt,
    bool? isActive,
  }) {
    return ReadingPlan(
      id: id ?? this.id,
      name: name ?? this.name,
      collection: collection ?? this.collection,
      progress: progress ?? this.progress,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  bool get isCompleted => progress.isCompleted;

  String get nextChapterText => progress.nextChapterText;

  String get nextChapterShortText => progress.nextChapterShortText;

  double get progressPercentage {
    if (progress.isCompleted) return 1.0;
    if (progress.books.isEmpty) return 0.0;

    final counts = progress.chapterCounts.isNotEmpty
        ? progress.chapterCounts
        : BibleChapterCatalog.forTranslation(BibleTranslation.cpdv);

    var totalChapters = 0;
    for (final book in progress.books) {
      totalChapters += counts[book] ?? 0;
    }
    if (totalChapters == 0) return 0.0;

    var completedChapters = 0;
    final currentBookIndex = progress.bookIndex.clamp(
      0,
      progress.books.length - 1,
    );
    for (var index = 0; index < currentBookIndex; index++) {
      completedChapters += counts[progress.books[index]] ?? 0;
    }

    final currentBookChapters = counts[progress.currentBook] ?? 0;
    final completedInCurrentBook = (progress.currentChapter - 1)
        .clamp(0, currentBookChapters)
        .toInt();
    completedChapters += completedInCurrentBook;

    return (completedChapters / totalChapters).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'collection': collection.name,
      'progress': progress.toJson(),
      'createdAt': createdAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'isActive': isActive,
    };
  }

  factory ReadingPlan.fromJson(Map<String, dynamic> json) {
    return ReadingPlan(
      id: json['id'],
      name: json['name'] ?? 'Reading Plan',
      collection: BookCollection.values.firstWhere(
        (e) => e.name == json['collection'],
      ),
      progress: ReadingProgress.fromJson(json['progress']),
      createdAt: DateTime.parse(json['createdAt']),
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'])
          : null,
      isActive: json['isActive'] ?? true,
    );
  }
}

/// Simplified manager class for handling multiple reading plans
class ReadingPlanManager {
  final List<ReadingPlan> plans;
  final DateTime lastUpdated;
  final bool hasReadAnythingToday;
  final DateTime lastResetDate;

  const ReadingPlanManager({
    required this.plans,
    required this.lastUpdated,
    required this.hasReadAnythingToday,
    required this.lastResetDate,
  });

  factory ReadingPlanManager.empty() {
    final now = DateTime.now();
    return ReadingPlanManager(
      plans: [],
      lastUpdated: now,
      hasReadAnythingToday: false,
      lastResetDate: _normalizeToMidnight(now),
    );
  }

  /// Helper method to normalize DateTime to midnight of the same day
  static DateTime _normalizeToMidnight(DateTime dateTime) {
    return DateTime(dateTime.year, dateTime.month, dateTime.day);
  }

  List<ReadingPlan> get activePlans =>
      plans.where((plan) => plan.isActive && !plan.isCompleted).toList();
  List<ReadingPlan> get completedPlans =>
      plans.where((plan) => plan.isCompleted).toList();
  List<ReadingPlan> get pausedPlans =>
      plans.where((plan) => !plan.isActive && !plan.isCompleted).toList();

  bool canAddNewPlan() {
    return activePlans.length < maxSimultaneousPlans;
  }

  ReadingPlanManager addPlan(ReadingPlan plan) {
    if (!canAddNewPlan()) {
      throw Exception(
        'Maximum number of simultaneous plans ($maxSimultaneousPlans) reached',
      );
    }

    return copyWith(plans: [...plans, plan], lastUpdated: DateTime.now());
  }

  ReadingPlanManager updatePlan(ReadingPlan updatedPlan) {
    final updatedPlans = plans.map((plan) {
      return plan.id == updatedPlan.id ? updatedPlan : plan;
    }).toList();

    return copyWith(plans: updatedPlans, lastUpdated: DateTime.now());
  }

  ReadingPlanManager removePlan(String planId) {
    return copyWith(
      plans: plans.where((plan) => plan.id != planId).toList(),
      lastUpdated: DateTime.now(),
    );
  }

  ReadingPlanManager markReadToday() {
    return copyWith(hasReadAnythingToday: true, lastUpdated: DateTime.now());
  }

  ReadingPlanManager copyWith({
    List<ReadingPlan>? plans,
    DateTime? lastUpdated,
    bool? hasReadAnythingToday,
    DateTime? lastResetDate,
  }) {
    return ReadingPlanManager(
      plans: plans ?? this.plans,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      hasReadAnythingToday: hasReadAnythingToday ?? this.hasReadAnythingToday,
      lastResetDate: lastResetDate ?? this.lastResetDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'plans': plans.map((plan) => plan.toJson()).toList(),
      'lastUpdated': lastUpdated.toIso8601String(),
      'hasReadAnythingToday': hasReadAnythingToday,
      'lastResetDate': lastResetDate.toIso8601String(),
    };
  }

  factory ReadingPlanManager.fromJson(Map<String, dynamic> json) {
    final lastUpdated = DateTime.parse(json['lastUpdated']);
    return ReadingPlanManager(
      plans: (json['plans'] as List)
          .map((planJson) => ReadingPlan.fromJson(planJson))
          .toList(),
      lastUpdated: lastUpdated,
      hasReadAnythingToday: json['hasReadAnythingToday'] ?? false,
      lastResetDate: json['lastResetDate'] != null
          ? _normalizeToMidnight(DateTime.parse(json['lastResetDate']))
          : _normalizeToMidnight(lastUpdated),
    );
  }

  /// Check if we need to reset daily status (new day detected)
  bool get needsDailyReset {
    final now = DateTime.now();
    final resetDate = DateTime(
      lastResetDate.year,
      lastResetDate.month,
      lastResetDate.day,
    );
    final currentDate = DateTime(now.year, now.month, now.day);
    return currentDate.isAfter(resetDate);
  }
}

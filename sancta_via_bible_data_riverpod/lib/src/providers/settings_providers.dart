import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bible_data/bible_data.dart';

/// Provider for the selected Bible translation
final selectedBibleTranslationProvider = StateProvider<BibleTranslation>((ref) {
  return BibleTranslation.cpdv; // Default to Catholic Public Domain Version
});

/// Search settings model
class SearchSettings {
  final bool caseSensitive;
  final bool wholeWords;
  final bool oldTestamentOnly;
  final bool newTestamentOnly;
  final int maxResults;
  final bool highlightResults;
  final bool groupByBook;

  const SearchSettings({
    this.caseSensitive = false,
    this.wholeWords = false,
    this.oldTestamentOnly = false,
    this.newTestamentOnly = false,
    this.maxResults = 50,
    this.highlightResults = true,
    this.groupByBook = false,
  });

  SearchSettings copyWith({
    bool? caseSensitive,
    bool? wholeWords,
    bool? oldTestamentOnly,
    bool? newTestamentOnly,
    int? maxResults,
    bool? highlightResults,
    bool? groupByBook,
  }) {
    return SearchSettings(
      caseSensitive: caseSensitive ?? this.caseSensitive,
      wholeWords: wholeWords ?? this.wholeWords,
      oldTestamentOnly: oldTestamentOnly ?? this.oldTestamentOnly,
      newTestamentOnly: newTestamentOnly ?? this.newTestamentOnly,
      maxResults: maxResults ?? this.maxResults,
      highlightResults: highlightResults ?? this.highlightResults,
      groupByBook: groupByBook ?? this.groupByBook,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SearchSettings &&
            runtimeType == other.runtimeType &&
            caseSensitive == other.caseSensitive &&
            wholeWords == other.wholeWords &&
            oldTestamentOnly == other.oldTestamentOnly &&
            newTestamentOnly == other.newTestamentOnly &&
            maxResults == other.maxResults &&
            highlightResults == other.highlightResults &&
            groupByBook == other.groupByBook;
  }

  @override
  int get hashCode {
    return Object.hash(
      caseSensitive,
      wholeWords,
      oldTestamentOnly,
      newTestamentOnly,
      maxResults,
      highlightResults,
      groupByBook,
    );
  }
}

/// Provider for search settings
final searchSettingsProvider =
    StateNotifierProvider<SearchSettingsNotifier, SearchSettings>((ref) {
      return SearchSettingsNotifier();
    });

/// StateNotifier for managing search settings
class SearchSettingsNotifier extends StateNotifier<SearchSettings> {
  SearchSettingsNotifier() : super(const SearchSettings());

  /// Toggle case sensitive search
  void toggleCaseSensitive() {
    state = state.copyWith(caseSensitive: !state.caseSensitive);
  }

  /// Toggle whole words search
  void toggleWholeWords() {
    state = state.copyWith(wholeWords: !state.wholeWords);
  }

  /// Toggle Old Testament only search
  void toggleOldTestamentOnly() {
    state = state.copyWith(
      oldTestamentOnly: !state.oldTestamentOnly,
      newTestamentOnly: false, // Disable NT if OT is enabled
    );
  }

  /// Toggle New Testament only search
  void toggleNewTestamentOnly() {
    state = state.copyWith(
      newTestamentOnly: !state.newTestamentOnly,
      oldTestamentOnly: false, // Disable OT if NT is enabled
    );
  }

  /// Update max results
  void updateMaxResults(int maxResults) {
    state = state.copyWith(maxResults: maxResults);
  }

  /// Toggle highlight results
  void toggleHighlightResults() {
    state = state.copyWith(highlightResults: !state.highlightResults);
  }

  /// Toggle group by book
  void toggleGroupByBook() {
    state = state.copyWith(groupByBook: !state.groupByBook);
  }

  /// Reset to defaults
  void resetToDefaults() {
    state = const SearchSettings();
  }

  /// Load settings from storage (to be implemented by apps)
  void loadSettings(SearchSettings settings) {
    state = settings;
  }
}

/// Provider for available font families
final availableFontFamiliesProvider = Provider<List<String>>((ref) {
  return [
    'System',
    'Serif',
    'Sans-Serif',
    'Monospace',
    'Georgia',
    'Times New Roman',
    'Arial',
    'Helvetica',
    'Roboto',
    'Open Sans',
  ];
});

/// Provider for font size options
final fontSizeOptionsProvider = Provider<List<double>>((ref) {
  return [12.0, 14.0, 16.0, 18.0, 20.0, 22.0, 24.0, 26.0, 28.0, 30.0];
});

/// Provider for line height options
final lineHeightOptionsProvider = Provider<List<double>>((ref) {
  return [1.0, 1.2, 1.4, 1.5, 1.6, 1.8, 2.0];
});

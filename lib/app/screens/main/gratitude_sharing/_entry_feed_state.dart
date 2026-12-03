part of '../gratitude_sharing_screen.dart';

class _EntryFeedState {
  final List<JournalEntry> entries = <JournalEntry>[];
  bool isInitialLoading = false;
  bool isLoadingMore = false;
  bool hasMore = true;
  bool hasLoaded = false;
  Object? loadError;

  void reset() {
    entries.clear();
    hasMore = true;
    hasLoaded = false;
  }
}

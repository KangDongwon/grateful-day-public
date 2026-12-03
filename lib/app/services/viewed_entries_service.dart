import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

abstract class ViewedEntriesService {
  Future<Set<String>> loadViewedToday();
  Future<void> markViewed(String entryId);
  Future<Set<String>> loadViewedGuides();
  Future<void> markGuideViewed(String guideId);

  /// 오늘 한 번이라도 mind 리액션을 남겼는지.
  Future<bool> hasLeftMindToday();
  Future<void> markMindLeftToday();
}

class SharedPrefsViewedEntriesService implements ViewedEntriesService {
  SharedPrefsViewedEntriesService({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const _storageKey = 'gratitude_viewed_entries_v1';
  static const _guideStorageKey = 'gratitude_viewed_guides_v1';
  static const _mindLeftDateKey = 'gratitude_mind_left_date_v1';
  final DateTime Function() _now;

  String _today() {
    final n = _now();
    return '${n.year.toString().padLeft(4, '0')}-'
        '${n.month.toString().padLeft(2, '0')}-'
        '${n.day.toString().padLeft(2, '0')}';
  }

  @override
  Future<Set<String>> loadViewedToday() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      return <String>{};
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <String>{};
      if (decoded['date'] != _today()) {
        // Stale (yesterday or earlier); clean it up.
        await prefs.remove(_storageKey);
        return <String>{};
      }
      final ids = decoded['ids'];
      if (ids is! List) return <String>{};
      return ids.whereType<String>().toSet();
    } catch (_) {
      await prefs.remove(_storageKey);
      return <String>{};
    }
  }

  @override
  Future<void> markViewed(String entryId) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadViewedToday();
    if (existing.contains(entryId)) return;
    existing.add(entryId);
    final payload = jsonEncode({
      'date': _today(),
      'ids': existing.toList(growable: false),
    });
    await prefs.setString(_storageKey, payload);
  }

  @override
  Future<Set<String>> loadViewedGuides() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_guideStorageKey);
    if (raw == null) return <String>{};
    return raw.toSet();
  }

  @override
  Future<void> markGuideViewed(String guideId) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadViewedGuides();
    if (existing.contains(guideId)) return;
    existing.add(guideId);
    await prefs.setStringList(
      _guideStorageKey,
      existing.toList(growable: false),
    );
  }

  @override
  Future<bool> hasLeftMindToday() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_mindLeftDateKey) == _today();
  }

  @override
  Future<void> markMindLeftToday() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_mindLeftDateKey, _today());
  }
}

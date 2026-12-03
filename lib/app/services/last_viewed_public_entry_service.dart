import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences 에 사용자가 공개일기 화면에서 마지막으로 본 entryId 1 개를
/// 보관. 오른쪽 스와이프 (앞으로) 일 때만 갱신 — 왼쪽 스와이프나 가이드 카드는
/// 무시 (호출자 책임).
abstract class LastViewedPublicEntryService {
  Future<String?> load();
  Future<void> save(String entryId);
  Future<void> clear();
}

class PrefsLastViewedPublicEntryService
    implements LastViewedPublicEntryService {
  PrefsLastViewedPublicEntryService();

  static const _prefKey = 'lastViewedPublicEntryId';

  @override
  Future<String?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_prefKey);
    if (value == null || value.isEmpty) return null;
    return value;
  }

  @override
  Future<void> save(String entryId) async {
    if (entryId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, entryId);
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey);
  }
}

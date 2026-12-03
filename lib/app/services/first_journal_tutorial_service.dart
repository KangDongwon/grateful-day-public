import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';

abstract class FirstJournalTutorialService {
  Future<bool> hasCompletedFirstJournal();
  Future<bool> markFirstJournalCompletedIfNeeded();
}

class SharedPreferencesFirstJournalTutorialService
    implements FirstJournalTutorialService {
  SharedPreferencesFirstJournalTutorialService({
    required AuthService authService,
  }) : _authService = authService;

  final AuthService _authService;

  @override
  Future<bool> hasCompletedFirstJournal() async {
    final user = _authService.currentUser;
    if (user == null) {
      return false;
    }

    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_firstJournalCompletedKeyFor(user.uid)) ?? false;
  }

  @override
  Future<bool> markFirstJournalCompletedIfNeeded() async {
    final user = _authService.currentUser;
    if (user == null) {
      return false;
    }

    final preferences = await SharedPreferences.getInstance();
    final key = _firstJournalCompletedKeyFor(user.uid);
    final hasCompleted = preferences.getBool(key) ?? false;
    if (hasCompleted) {
      return false;
    }

    await preferences.setBool(key, true);
    return true;
  }

  String _firstJournalCompletedKeyFor(String uid) =>
      'first_journal_tutorial.completed.$uid';
}

enum JournalReactionType { cheer, celebrate, joy, comfort, calm, mind }

extension JournalReactionTypeX on JournalReactionType {
  String get value => switch (this) {
    JournalReactionType.cheer => 'cheer',
    JournalReactionType.celebrate => 'celebrate',
    JournalReactionType.joy => 'joy',
    JournalReactionType.comfort => 'comfort',
    JournalReactionType.calm => 'calm',
    JournalReactionType.mind => 'mind',
  };

  static JournalReactionType? fromValue(String? value) {
    return switch (value) {
      'cheer' => JournalReactionType.cheer,
      'celebrate' => JournalReactionType.celebrate,
      'joy' => JournalReactionType.joy,
      'comfort' => JournalReactionType.comfort,
      'calm' => JournalReactionType.calm,
      'mind' => JournalReactionType.mind,
      _ => null,
    };
  }
}

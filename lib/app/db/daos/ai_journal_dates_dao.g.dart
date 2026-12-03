// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ai_journal_dates_dao.dart';

// ignore_for_file: type=lint
mixin _$AiJournalDatesDaoMixin on DatabaseAccessor<AppDatabase> {
  $AiJournalDatesTable get aiJournalDates => attachedDatabase.aiJournalDates;
  AiJournalDatesDaoManager get managers => AiJournalDatesDaoManager(this);
}

class AiJournalDatesDaoManager {
  final _$AiJournalDatesDaoMixin _db;
  AiJournalDatesDaoManager(this._db);
  $$AiJournalDatesTableTableManager get aiJournalDates =>
      $$AiJournalDatesTableTableManager(
        _db.attachedDatabase,
        _db.aiJournalDates,
      );
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_journal_indexes_dao.dart';

// ignore_for_file: type=lint
mixin _$PublicJournalIndexesDaoMixin on DatabaseAccessor<AppDatabase> {
  $PublicJournalIndexesTable get publicJournalIndexes =>
      attachedDatabase.publicJournalIndexes;
  PublicJournalIndexesDaoManager get managers =>
      PublicJournalIndexesDaoManager(this);
}

class PublicJournalIndexesDaoManager {
  final _$PublicJournalIndexesDaoMixin _db;
  PublicJournalIndexesDaoManager(this._db);
  $$PublicJournalIndexesTableTableManager get publicJournalIndexes =>
      $$PublicJournalIndexesTableTableManager(
        _db.attachedDatabase,
        _db.publicJournalIndexes,
      );
}

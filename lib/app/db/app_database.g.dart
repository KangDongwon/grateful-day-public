// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ProfilesTable extends Profiles
    with TableInfo<$ProfilesTable, ProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _uidMeta = const VerificationMeta('uid');
  @override
  late final GeneratedColumn<String> uid = GeneratedColumn<String>(
    'uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nicknameMeta = const VerificationMeta(
    'nickname',
  );
  @override
  late final GeneratedColumn<String> nickname = GeneratedColumn<String>(
    'nickname',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _countryCodeMeta = const VerificationMeta(
    'countryCode',
  );
  @override
  late final GeneratedColumn<String> countryCode = GeneratedColumn<String>(
    'country_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _photoPathMeta = const VerificationMeta(
    'photoPath',
  );
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
    'photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bioMeta = const VerificationMeta('bio');
  @override
  late final GeneratedColumn<String> bio = GeneratedColumn<String>(
    'bio',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bioUsMeta = const VerificationMeta('bioUs');
  @override
  late final GeneratedColumn<String> bioUs = GeneratedColumn<String>(
    'bio_us',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bioJpMeta = const VerificationMeta('bioJp');
  @override
  late final GeneratedColumn<String> bioJp = GeneratedColumn<String>(
    'bio_jp',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bioKrMeta = const VerificationMeta('bioKr');
  @override
  late final GeneratedColumn<String> bioKr = GeneratedColumn<String>(
    'bio_kr',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isAiMeta = const VerificationMeta('isAi');
  @override
  late final GeneratedColumn<bool> isAi = GeneratedColumn<bool>(
    'is_ai',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_ai" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _aiStyleMeta = const VerificationMeta(
    'aiStyle',
  );
  @override
  late final GeneratedColumn<String> aiStyle = GeneratedColumn<String>(
    'ai_style',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _journalWrittenCountMeta =
      const VerificationMeta('journalWrittenCount');
  @override
  late final GeneratedColumn<int> journalWrittenCount = GeneratedColumn<int>(
    'journal_written_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastJournalWrittenAtMeta =
      const VerificationMeta('lastJournalWrittenAt');
  @override
  late final GeneratedColumn<DateTime> lastJournalWrittenAt =
      GeneratedColumn<DateTime>(
        'last_journal_written_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    uid,
    nickname,
    countryCode,
    photoPath,
    bio,
    bioUs,
    bioJp,
    bioKr,
    isAi,
    aiStyle,
    journalWrittenCount,
    lastJournalWrittenAt,
    version,
    createdAt,
    updatedAt,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('uid')) {
      context.handle(
        _uidMeta,
        uid.isAcceptableOrUnknown(data['uid']!, _uidMeta),
      );
    } else if (isInserting) {
      context.missing(_uidMeta);
    }
    if (data.containsKey('nickname')) {
      context.handle(
        _nicknameMeta,
        nickname.isAcceptableOrUnknown(data['nickname']!, _nicknameMeta),
      );
    }
    if (data.containsKey('country_code')) {
      context.handle(
        _countryCodeMeta,
        countryCode.isAcceptableOrUnknown(
          data['country_code']!,
          _countryCodeMeta,
        ),
      );
    }
    if (data.containsKey('photo_path')) {
      context.handle(
        _photoPathMeta,
        photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta),
      );
    }
    if (data.containsKey('bio')) {
      context.handle(
        _bioMeta,
        bio.isAcceptableOrUnknown(data['bio']!, _bioMeta),
      );
    }
    if (data.containsKey('bio_us')) {
      context.handle(
        _bioUsMeta,
        bioUs.isAcceptableOrUnknown(data['bio_us']!, _bioUsMeta),
      );
    }
    if (data.containsKey('bio_jp')) {
      context.handle(
        _bioJpMeta,
        bioJp.isAcceptableOrUnknown(data['bio_jp']!, _bioJpMeta),
      );
    }
    if (data.containsKey('bio_kr')) {
      context.handle(
        _bioKrMeta,
        bioKr.isAcceptableOrUnknown(data['bio_kr']!, _bioKrMeta),
      );
    }
    if (data.containsKey('is_ai')) {
      context.handle(
        _isAiMeta,
        isAi.isAcceptableOrUnknown(data['is_ai']!, _isAiMeta),
      );
    }
    if (data.containsKey('ai_style')) {
      context.handle(
        _aiStyleMeta,
        aiStyle.isAcceptableOrUnknown(data['ai_style']!, _aiStyleMeta),
      );
    }
    if (data.containsKey('journal_written_count')) {
      context.handle(
        _journalWrittenCountMeta,
        journalWrittenCount.isAcceptableOrUnknown(
          data['journal_written_count']!,
          _journalWrittenCountMeta,
        ),
      );
    }
    if (data.containsKey('last_journal_written_at')) {
      context.handle(
        _lastJournalWrittenAtMeta,
        lastJournalWrittenAt.isAcceptableOrUnknown(
          data['last_journal_written_at']!,
          _lastJournalWrittenAtMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {uid};
  @override
  ProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfileRow(
      uid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uid'],
      )!,
      nickname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nickname'],
      )!,
      countryCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country_code'],
      )!,
      photoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_path'],
      ),
      bio: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bio'],
      ),
      bioUs: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bio_us'],
      ),
      bioJp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bio_jp'],
      ),
      bioKr: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bio_kr'],
      ),
      isAi: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_ai'],
      )!,
      aiStyle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ai_style'],
      ),
      journalWrittenCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}journal_written_count'],
      )!,
      lastJournalWrittenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_journal_written_at'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $ProfilesTable createAlias(String alias) {
    return $ProfilesTable(attachedDatabase, alias);
  }
}

class ProfileRow extends DataClass implements Insertable<ProfileRow> {
  final String uid;
  final String nickname;
  final String countryCode;
  final String? photoPath;
  final String? bio;
  final String? bioUs;
  final String? bioJp;
  final String? bioKr;
  final bool isAi;
  final String? aiStyle;
  final int journalWrittenCount;

  /// AI 전용 — 마지막 일기 작성 시각.
  final DateTime? lastJournalWrittenAt;
  final int version;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime cachedAt;
  const ProfileRow({
    required this.uid,
    required this.nickname,
    required this.countryCode,
    this.photoPath,
    this.bio,
    this.bioUs,
    this.bioJp,
    this.bioKr,
    required this.isAi,
    this.aiStyle,
    required this.journalWrittenCount,
    this.lastJournalWrittenAt,
    required this.version,
    this.createdAt,
    this.updatedAt,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['uid'] = Variable<String>(uid);
    map['nickname'] = Variable<String>(nickname);
    map['country_code'] = Variable<String>(countryCode);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    if (!nullToAbsent || bio != null) {
      map['bio'] = Variable<String>(bio);
    }
    if (!nullToAbsent || bioUs != null) {
      map['bio_us'] = Variable<String>(bioUs);
    }
    if (!nullToAbsent || bioJp != null) {
      map['bio_jp'] = Variable<String>(bioJp);
    }
    if (!nullToAbsent || bioKr != null) {
      map['bio_kr'] = Variable<String>(bioKr);
    }
    map['is_ai'] = Variable<bool>(isAi);
    if (!nullToAbsent || aiStyle != null) {
      map['ai_style'] = Variable<String>(aiStyle);
    }
    map['journal_written_count'] = Variable<int>(journalWrittenCount);
    if (!nullToAbsent || lastJournalWrittenAt != null) {
      map['last_journal_written_at'] = Variable<DateTime>(lastJournalWrittenAt);
    }
    map['version'] = Variable<int>(version);
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  ProfilesCompanion toCompanion(bool nullToAbsent) {
    return ProfilesCompanion(
      uid: Value(uid),
      nickname: Value(nickname),
      countryCode: Value(countryCode),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      bio: bio == null && nullToAbsent ? const Value.absent() : Value(bio),
      bioUs: bioUs == null && nullToAbsent
          ? const Value.absent()
          : Value(bioUs),
      bioJp: bioJp == null && nullToAbsent
          ? const Value.absent()
          : Value(bioJp),
      bioKr: bioKr == null && nullToAbsent
          ? const Value.absent()
          : Value(bioKr),
      isAi: Value(isAi),
      aiStyle: aiStyle == null && nullToAbsent
          ? const Value.absent()
          : Value(aiStyle),
      journalWrittenCount: Value(journalWrittenCount),
      lastJournalWrittenAt: lastJournalWrittenAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastJournalWrittenAt),
      version: Value(version),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      cachedAt: Value(cachedAt),
    );
  }

  factory ProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfileRow(
      uid: serializer.fromJson<String>(json['uid']),
      nickname: serializer.fromJson<String>(json['nickname']),
      countryCode: serializer.fromJson<String>(json['countryCode']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      bio: serializer.fromJson<String?>(json['bio']),
      bioUs: serializer.fromJson<String?>(json['bioUs']),
      bioJp: serializer.fromJson<String?>(json['bioJp']),
      bioKr: serializer.fromJson<String?>(json['bioKr']),
      isAi: serializer.fromJson<bool>(json['isAi']),
      aiStyle: serializer.fromJson<String?>(json['aiStyle']),
      journalWrittenCount: serializer.fromJson<int>(
        json['journalWrittenCount'],
      ),
      lastJournalWrittenAt: serializer.fromJson<DateTime?>(
        json['lastJournalWrittenAt'],
      ),
      version: serializer.fromJson<int>(json['version']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'uid': serializer.toJson<String>(uid),
      'nickname': serializer.toJson<String>(nickname),
      'countryCode': serializer.toJson<String>(countryCode),
      'photoPath': serializer.toJson<String?>(photoPath),
      'bio': serializer.toJson<String?>(bio),
      'bioUs': serializer.toJson<String?>(bioUs),
      'bioJp': serializer.toJson<String?>(bioJp),
      'bioKr': serializer.toJson<String?>(bioKr),
      'isAi': serializer.toJson<bool>(isAi),
      'aiStyle': serializer.toJson<String?>(aiStyle),
      'journalWrittenCount': serializer.toJson<int>(journalWrittenCount),
      'lastJournalWrittenAt': serializer.toJson<DateTime?>(
        lastJournalWrittenAt,
      ),
      'version': serializer.toJson<int>(version),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  ProfileRow copyWith({
    String? uid,
    String? nickname,
    String? countryCode,
    Value<String?> photoPath = const Value.absent(),
    Value<String?> bio = const Value.absent(),
    Value<String?> bioUs = const Value.absent(),
    Value<String?> bioJp = const Value.absent(),
    Value<String?> bioKr = const Value.absent(),
    bool? isAi,
    Value<String?> aiStyle = const Value.absent(),
    int? journalWrittenCount,
    Value<DateTime?> lastJournalWrittenAt = const Value.absent(),
    int? version,
    Value<DateTime?> createdAt = const Value.absent(),
    Value<DateTime?> updatedAt = const Value.absent(),
    DateTime? cachedAt,
  }) => ProfileRow(
    uid: uid ?? this.uid,
    nickname: nickname ?? this.nickname,
    countryCode: countryCode ?? this.countryCode,
    photoPath: photoPath.present ? photoPath.value : this.photoPath,
    bio: bio.present ? bio.value : this.bio,
    bioUs: bioUs.present ? bioUs.value : this.bioUs,
    bioJp: bioJp.present ? bioJp.value : this.bioJp,
    bioKr: bioKr.present ? bioKr.value : this.bioKr,
    isAi: isAi ?? this.isAi,
    aiStyle: aiStyle.present ? aiStyle.value : this.aiStyle,
    journalWrittenCount: journalWrittenCount ?? this.journalWrittenCount,
    lastJournalWrittenAt: lastJournalWrittenAt.present
        ? lastJournalWrittenAt.value
        : this.lastJournalWrittenAt,
    version: version ?? this.version,
    createdAt: createdAt.present ? createdAt.value : this.createdAt,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  ProfileRow copyWithCompanion(ProfilesCompanion data) {
    return ProfileRow(
      uid: data.uid.present ? data.uid.value : this.uid,
      nickname: data.nickname.present ? data.nickname.value : this.nickname,
      countryCode: data.countryCode.present
          ? data.countryCode.value
          : this.countryCode,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      bio: data.bio.present ? data.bio.value : this.bio,
      bioUs: data.bioUs.present ? data.bioUs.value : this.bioUs,
      bioJp: data.bioJp.present ? data.bioJp.value : this.bioJp,
      bioKr: data.bioKr.present ? data.bioKr.value : this.bioKr,
      isAi: data.isAi.present ? data.isAi.value : this.isAi,
      aiStyle: data.aiStyle.present ? data.aiStyle.value : this.aiStyle,
      journalWrittenCount: data.journalWrittenCount.present
          ? data.journalWrittenCount.value
          : this.journalWrittenCount,
      lastJournalWrittenAt: data.lastJournalWrittenAt.present
          ? data.lastJournalWrittenAt.value
          : this.lastJournalWrittenAt,
      version: data.version.present ? data.version.value : this.version,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRow(')
          ..write('uid: $uid, ')
          ..write('nickname: $nickname, ')
          ..write('countryCode: $countryCode, ')
          ..write('photoPath: $photoPath, ')
          ..write('bio: $bio, ')
          ..write('bioUs: $bioUs, ')
          ..write('bioJp: $bioJp, ')
          ..write('bioKr: $bioKr, ')
          ..write('isAi: $isAi, ')
          ..write('aiStyle: $aiStyle, ')
          ..write('journalWrittenCount: $journalWrittenCount, ')
          ..write('lastJournalWrittenAt: $lastJournalWrittenAt, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    uid,
    nickname,
    countryCode,
    photoPath,
    bio,
    bioUs,
    bioJp,
    bioKr,
    isAi,
    aiStyle,
    journalWrittenCount,
    lastJournalWrittenAt,
    version,
    createdAt,
    updatedAt,
    cachedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfileRow &&
          other.uid == this.uid &&
          other.nickname == this.nickname &&
          other.countryCode == this.countryCode &&
          other.photoPath == this.photoPath &&
          other.bio == this.bio &&
          other.bioUs == this.bioUs &&
          other.bioJp == this.bioJp &&
          other.bioKr == this.bioKr &&
          other.isAi == this.isAi &&
          other.aiStyle == this.aiStyle &&
          other.journalWrittenCount == this.journalWrittenCount &&
          other.lastJournalWrittenAt == this.lastJournalWrittenAt &&
          other.version == this.version &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.cachedAt == this.cachedAt);
}

class ProfilesCompanion extends UpdateCompanion<ProfileRow> {
  final Value<String> uid;
  final Value<String> nickname;
  final Value<String> countryCode;
  final Value<String?> photoPath;
  final Value<String?> bio;
  final Value<String?> bioUs;
  final Value<String?> bioJp;
  final Value<String?> bioKr;
  final Value<bool> isAi;
  final Value<String?> aiStyle;
  final Value<int> journalWrittenCount;
  final Value<DateTime?> lastJournalWrittenAt;
  final Value<int> version;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const ProfilesCompanion({
    this.uid = const Value.absent(),
    this.nickname = const Value.absent(),
    this.countryCode = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.bio = const Value.absent(),
    this.bioUs = const Value.absent(),
    this.bioJp = const Value.absent(),
    this.bioKr = const Value.absent(),
    this.isAi = const Value.absent(),
    this.aiStyle = const Value.absent(),
    this.journalWrittenCount = const Value.absent(),
    this.lastJournalWrittenAt = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfilesCompanion.insert({
    required String uid,
    this.nickname = const Value.absent(),
    this.countryCode = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.bio = const Value.absent(),
    this.bioUs = const Value.absent(),
    this.bioJp = const Value.absent(),
    this.bioKr = const Value.absent(),
    this.isAi = const Value.absent(),
    this.aiStyle = const Value.absent(),
    this.journalWrittenCount = const Value.absent(),
    this.lastJournalWrittenAt = const Value.absent(),
    this.version = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : uid = Value(uid),
       cachedAt = Value(cachedAt);
  static Insertable<ProfileRow> custom({
    Expression<String>? uid,
    Expression<String>? nickname,
    Expression<String>? countryCode,
    Expression<String>? photoPath,
    Expression<String>? bio,
    Expression<String>? bioUs,
    Expression<String>? bioJp,
    Expression<String>? bioKr,
    Expression<bool>? isAi,
    Expression<String>? aiStyle,
    Expression<int>? journalWrittenCount,
    Expression<DateTime>? lastJournalWrittenAt,
    Expression<int>? version,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (uid != null) 'uid': uid,
      if (nickname != null) 'nickname': nickname,
      if (countryCode != null) 'country_code': countryCode,
      if (photoPath != null) 'photo_path': photoPath,
      if (bio != null) 'bio': bio,
      if (bioUs != null) 'bio_us': bioUs,
      if (bioJp != null) 'bio_jp': bioJp,
      if (bioKr != null) 'bio_kr': bioKr,
      if (isAi != null) 'is_ai': isAi,
      if (aiStyle != null) 'ai_style': aiStyle,
      if (journalWrittenCount != null)
        'journal_written_count': journalWrittenCount,
      if (lastJournalWrittenAt != null)
        'last_journal_written_at': lastJournalWrittenAt,
      if (version != null) 'version': version,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfilesCompanion copyWith({
    Value<String>? uid,
    Value<String>? nickname,
    Value<String>? countryCode,
    Value<String?>? photoPath,
    Value<String?>? bio,
    Value<String?>? bioUs,
    Value<String?>? bioJp,
    Value<String?>? bioKr,
    Value<bool>? isAi,
    Value<String?>? aiStyle,
    Value<int>? journalWrittenCount,
    Value<DateTime?>? lastJournalWrittenAt,
    Value<int>? version,
    Value<DateTime?>? createdAt,
    Value<DateTime?>? updatedAt,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return ProfilesCompanion(
      uid: uid ?? this.uid,
      nickname: nickname ?? this.nickname,
      countryCode: countryCode ?? this.countryCode,
      photoPath: photoPath ?? this.photoPath,
      bio: bio ?? this.bio,
      bioUs: bioUs ?? this.bioUs,
      bioJp: bioJp ?? this.bioJp,
      bioKr: bioKr ?? this.bioKr,
      isAi: isAi ?? this.isAi,
      aiStyle: aiStyle ?? this.aiStyle,
      journalWrittenCount: journalWrittenCount ?? this.journalWrittenCount,
      lastJournalWrittenAt: lastJournalWrittenAt ?? this.lastJournalWrittenAt,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (uid.present) {
      map['uid'] = Variable<String>(uid.value);
    }
    if (nickname.present) {
      map['nickname'] = Variable<String>(nickname.value);
    }
    if (countryCode.present) {
      map['country_code'] = Variable<String>(countryCode.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (bio.present) {
      map['bio'] = Variable<String>(bio.value);
    }
    if (bioUs.present) {
      map['bio_us'] = Variable<String>(bioUs.value);
    }
    if (bioJp.present) {
      map['bio_jp'] = Variable<String>(bioJp.value);
    }
    if (bioKr.present) {
      map['bio_kr'] = Variable<String>(bioKr.value);
    }
    if (isAi.present) {
      map['is_ai'] = Variable<bool>(isAi.value);
    }
    if (aiStyle.present) {
      map['ai_style'] = Variable<String>(aiStyle.value);
    }
    if (journalWrittenCount.present) {
      map['journal_written_count'] = Variable<int>(journalWrittenCount.value);
    }
    if (lastJournalWrittenAt.present) {
      map['last_journal_written_at'] = Variable<DateTime>(
        lastJournalWrittenAt.value,
      );
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfilesCompanion(')
          ..write('uid: $uid, ')
          ..write('nickname: $nickname, ')
          ..write('countryCode: $countryCode, ')
          ..write('photoPath: $photoPath, ')
          ..write('bio: $bio, ')
          ..write('bioUs: $bioUs, ')
          ..write('bioJp: $bioJp, ')
          ..write('bioKr: $bioKr, ')
          ..write('isAi: $isAi, ')
          ..write('aiStyle: $aiStyle, ')
          ..write('journalWrittenCount: $journalWrittenCount, ')
          ..write('lastJournalWrittenAt: $lastJournalWrittenAt, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $JournalEntriesTable extends JournalEntries
    with TableInfo<$JournalEntriesTable, JournalEntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JournalEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authUidMeta = const VerificationMeta(
    'authUid',
  );
  @override
  late final GeneratedColumn<String> authUid = GeneratedColumn<String>(
    'auth_uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorNicknameMeta = const VerificationMeta(
    'authorNickname',
  );
  @override
  late final GeneratedColumn<String> authorNickname = GeneratedColumn<String>(
    'author_nickname',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _authorProfilePathMeta = const VerificationMeta(
    'authorProfilePath',
  );
  @override
  late final GeneratedColumn<String> authorProfilePath =
      GeneratedColumn<String>(
        'author_profile_path',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _authorCountryCodeMeta = const VerificationMeta(
    'authorCountryCode',
  );
  @override
  late final GeneratedColumn<String> authorCountryCode =
      GeneratedColumn<String>(
        'author_country_code',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _contentStyleRangesJsonMeta =
      const VerificationMeta('contentStyleRangesJson');
  @override
  late final GeneratedColumn<String> contentStyleRangesJson =
      GeneratedColumn<String>(
        'content_style_ranges_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _contentLengthMeta = const VerificationMeta(
    'contentLength',
  );
  @override
  late final GeneratedColumn<int> contentLength = GeneratedColumn<int>(
    'content_length',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _writtenAtMeta = const VerificationMeta(
    'writtenAt',
  );
  @override
  late final GeneratedColumn<DateTime> writtenAt = GeneratedColumn<DateTime>(
    'written_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _visibleUntilMeta = const VerificationMeta(
    'visibleUntil',
  );
  @override
  late final GeneratedColumn<DateTime> visibleUntil = GeneratedColumn<DateTime>(
    'visible_until',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _commentCountMeta = const VerificationMeta(
    'commentCount',
  );
  @override
  late final GeneratedColumn<int> commentCount = GeneratedColumn<int>(
    'comment_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<double> score = GeneratedColumn<double>(
    'score',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isReportedMeta = const VerificationMeta(
    'isReported',
  );
  @override
  late final GeneratedColumn<bool> isReported = GeneratedColumn<bool>(
    'is_reported',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_reported" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isAiMeta = const VerificationMeta('isAi');
  @override
  late final GeneratedColumn<bool> isAi = GeneratedColumn<bool>(
    'is_ai',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_ai" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _authorAiStyleMeta = const VerificationMeta(
    'authorAiStyle',
  );
  @override
  late final GeneratedColumn<String> authorAiStyle = GeneratedColumn<String>(
    'author_ai_style',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shouldArchiveMeta = const VerificationMeta(
    'shouldArchive',
  );
  @override
  late final GeneratedColumn<bool> shouldArchive = GeneratedColumn<bool>(
    'should_archive',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("should_archive" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _previousContentMeta = const VerificationMeta(
    'previousContent',
  );
  @override
  late final GeneratedColumn<String> previousContent = GeneratedColumn<String>(
    'previous_content',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reactionTypeCountsJsonMeta =
      const VerificationMeta('reactionTypeCountsJson');
  @override
  late final GeneratedColumn<String> reactionTypeCountsJson =
      GeneratedColumn<String>(
        'reaction_type_counts_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _myReactionTypesJsonMeta =
      const VerificationMeta('myReactionTypesJson');
  @override
  late final GeneratedColumn<String> myReactionTypesJson =
      GeneratedColumn<String>(
        'my_reaction_types_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    authUid,
    authorNickname,
    authorProfilePath,
    authorCountryCode,
    content,
    contentStyleRangesJson,
    contentLength,
    writtenAt,
    visibleUntil,
    commentCount,
    score,
    isReported,
    isAi,
    authorAiStyle,
    shouldArchive,
    previousContent,
    createdAt,
    updatedAt,
    reactionTypeCountsJson,
    myReactionTypesJson,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'journal_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<JournalEntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('auth_uid')) {
      context.handle(
        _authUidMeta,
        authUid.isAcceptableOrUnknown(data['auth_uid']!, _authUidMeta),
      );
    } else if (isInserting) {
      context.missing(_authUidMeta);
    }
    if (data.containsKey('author_nickname')) {
      context.handle(
        _authorNicknameMeta,
        authorNickname.isAcceptableOrUnknown(
          data['author_nickname']!,
          _authorNicknameMeta,
        ),
      );
    }
    if (data.containsKey('author_profile_path')) {
      context.handle(
        _authorProfilePathMeta,
        authorProfilePath.isAcceptableOrUnknown(
          data['author_profile_path']!,
          _authorProfilePathMeta,
        ),
      );
    }
    if (data.containsKey('author_country_code')) {
      context.handle(
        _authorCountryCodeMeta,
        authorCountryCode.isAcceptableOrUnknown(
          data['author_country_code']!,
          _authorCountryCodeMeta,
        ),
      );
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    }
    if (data.containsKey('content_style_ranges_json')) {
      context.handle(
        _contentStyleRangesJsonMeta,
        contentStyleRangesJson.isAcceptableOrUnknown(
          data['content_style_ranges_json']!,
          _contentStyleRangesJsonMeta,
        ),
      );
    }
    if (data.containsKey('content_length')) {
      context.handle(
        _contentLengthMeta,
        contentLength.isAcceptableOrUnknown(
          data['content_length']!,
          _contentLengthMeta,
        ),
      );
    }
    if (data.containsKey('written_at')) {
      context.handle(
        _writtenAtMeta,
        writtenAt.isAcceptableOrUnknown(data['written_at']!, _writtenAtMeta),
      );
    } else if (isInserting) {
      context.missing(_writtenAtMeta);
    }
    if (data.containsKey('visible_until')) {
      context.handle(
        _visibleUntilMeta,
        visibleUntil.isAcceptableOrUnknown(
          data['visible_until']!,
          _visibleUntilMeta,
        ),
      );
    }
    if (data.containsKey('comment_count')) {
      context.handle(
        _commentCountMeta,
        commentCount.isAcceptableOrUnknown(
          data['comment_count']!,
          _commentCountMeta,
        ),
      );
    }
    if (data.containsKey('score')) {
      context.handle(
        _scoreMeta,
        score.isAcceptableOrUnknown(data['score']!, _scoreMeta),
      );
    }
    if (data.containsKey('is_reported')) {
      context.handle(
        _isReportedMeta,
        isReported.isAcceptableOrUnknown(data['is_reported']!, _isReportedMeta),
      );
    }
    if (data.containsKey('is_ai')) {
      context.handle(
        _isAiMeta,
        isAi.isAcceptableOrUnknown(data['is_ai']!, _isAiMeta),
      );
    }
    if (data.containsKey('author_ai_style')) {
      context.handle(
        _authorAiStyleMeta,
        authorAiStyle.isAcceptableOrUnknown(
          data['author_ai_style']!,
          _authorAiStyleMeta,
        ),
      );
    }
    if (data.containsKey('should_archive')) {
      context.handle(
        _shouldArchiveMeta,
        shouldArchive.isAcceptableOrUnknown(
          data['should_archive']!,
          _shouldArchiveMeta,
        ),
      );
    }
    if (data.containsKey('previous_content')) {
      context.handle(
        _previousContentMeta,
        previousContent.isAcceptableOrUnknown(
          data['previous_content']!,
          _previousContentMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('reaction_type_counts_json')) {
      context.handle(
        _reactionTypeCountsJsonMeta,
        reactionTypeCountsJson.isAcceptableOrUnknown(
          data['reaction_type_counts_json']!,
          _reactionTypeCountsJsonMeta,
        ),
      );
    }
    if (data.containsKey('my_reaction_types_json')) {
      context.handle(
        _myReactionTypesJsonMeta,
        myReactionTypesJson.isAcceptableOrUnknown(
          data['my_reaction_types_json']!,
          _myReactionTypesJsonMeta,
        ),
      );
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JournalEntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JournalEntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      authUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}auth_uid'],
      )!,
      authorNickname: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_nickname'],
      )!,
      authorProfilePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_profile_path'],
      ),
      authorCountryCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_country_code'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      contentStyleRangesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_style_ranges_json'],
      ),
      contentLength: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}content_length'],
      )!,
      writtenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}written_at'],
      )!,
      visibleUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}visible_until'],
      ),
      commentCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}comment_count'],
      )!,
      score: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}score'],
      )!,
      isReported: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reported'],
      )!,
      isAi: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_ai'],
      )!,
      authorAiStyle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_ai_style'],
      ),
      shouldArchive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}should_archive'],
      )!,
      previousContent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_content'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
      reactionTypeCountsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reaction_type_counts_json'],
      ),
      myReactionTypesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}my_reaction_types_json'],
      ),
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $JournalEntriesTable createAlias(String alias) {
    return $JournalEntriesTable(attachedDatabase, alias);
  }
}

class JournalEntryRow extends DataClass implements Insertable<JournalEntryRow> {
  final String id;
  final String authUid;
  final String authorNickname;
  final String? authorProfilePath;
  final String authorCountryCode;
  final String content;
  final String? contentStyleRangesJson;
  final int contentLength;
  final DateTime writtenAt;
  final DateTime? visibleUntil;
  final int commentCount;
  final double score;
  final bool isReported;
  final bool isAi;
  final String? authorAiStyle;
  final bool shouldArchive;
  final String? previousContent;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? reactionTypeCountsJson;
  final String? myReactionTypesJson;
  final DateTime cachedAt;
  const JournalEntryRow({
    required this.id,
    required this.authUid,
    required this.authorNickname,
    this.authorProfilePath,
    required this.authorCountryCode,
    required this.content,
    this.contentStyleRangesJson,
    required this.contentLength,
    required this.writtenAt,
    this.visibleUntil,
    required this.commentCount,
    required this.score,
    required this.isReported,
    required this.isAi,
    this.authorAiStyle,
    required this.shouldArchive,
    this.previousContent,
    this.createdAt,
    this.updatedAt,
    this.reactionTypeCountsJson,
    this.myReactionTypesJson,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['auth_uid'] = Variable<String>(authUid);
    map['author_nickname'] = Variable<String>(authorNickname);
    if (!nullToAbsent || authorProfilePath != null) {
      map['author_profile_path'] = Variable<String>(authorProfilePath);
    }
    map['author_country_code'] = Variable<String>(authorCountryCode);
    map['content'] = Variable<String>(content);
    if (!nullToAbsent || contentStyleRangesJson != null) {
      map['content_style_ranges_json'] = Variable<String>(
        contentStyleRangesJson,
      );
    }
    map['content_length'] = Variable<int>(contentLength);
    map['written_at'] = Variable<DateTime>(writtenAt);
    if (!nullToAbsent || visibleUntil != null) {
      map['visible_until'] = Variable<DateTime>(visibleUntil);
    }
    map['comment_count'] = Variable<int>(commentCount);
    map['score'] = Variable<double>(score);
    map['is_reported'] = Variable<bool>(isReported);
    map['is_ai'] = Variable<bool>(isAi);
    if (!nullToAbsent || authorAiStyle != null) {
      map['author_ai_style'] = Variable<String>(authorAiStyle);
    }
    map['should_archive'] = Variable<bool>(shouldArchive);
    if (!nullToAbsent || previousContent != null) {
      map['previous_content'] = Variable<String>(previousContent);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<DateTime>(createdAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    if (!nullToAbsent || reactionTypeCountsJson != null) {
      map['reaction_type_counts_json'] = Variable<String>(
        reactionTypeCountsJson,
      );
    }
    if (!nullToAbsent || myReactionTypesJson != null) {
      map['my_reaction_types_json'] = Variable<String>(myReactionTypesJson);
    }
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  JournalEntriesCompanion toCompanion(bool nullToAbsent) {
    return JournalEntriesCompanion(
      id: Value(id),
      authUid: Value(authUid),
      authorNickname: Value(authorNickname),
      authorProfilePath: authorProfilePath == null && nullToAbsent
          ? const Value.absent()
          : Value(authorProfilePath),
      authorCountryCode: Value(authorCountryCode),
      content: Value(content),
      contentStyleRangesJson: contentStyleRangesJson == null && nullToAbsent
          ? const Value.absent()
          : Value(contentStyleRangesJson),
      contentLength: Value(contentLength),
      writtenAt: Value(writtenAt),
      visibleUntil: visibleUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(visibleUntil),
      commentCount: Value(commentCount),
      score: Value(score),
      isReported: Value(isReported),
      isAi: Value(isAi),
      authorAiStyle: authorAiStyle == null && nullToAbsent
          ? const Value.absent()
          : Value(authorAiStyle),
      shouldArchive: Value(shouldArchive),
      previousContent: previousContent == null && nullToAbsent
          ? const Value.absent()
          : Value(previousContent),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      reactionTypeCountsJson: reactionTypeCountsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(reactionTypeCountsJson),
      myReactionTypesJson: myReactionTypesJson == null && nullToAbsent
          ? const Value.absent()
          : Value(myReactionTypesJson),
      cachedAt: Value(cachedAt),
    );
  }

  factory JournalEntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JournalEntryRow(
      id: serializer.fromJson<String>(json['id']),
      authUid: serializer.fromJson<String>(json['authUid']),
      authorNickname: serializer.fromJson<String>(json['authorNickname']),
      authorProfilePath: serializer.fromJson<String?>(
        json['authorProfilePath'],
      ),
      authorCountryCode: serializer.fromJson<String>(json['authorCountryCode']),
      content: serializer.fromJson<String>(json['content']),
      contentStyleRangesJson: serializer.fromJson<String?>(
        json['contentStyleRangesJson'],
      ),
      contentLength: serializer.fromJson<int>(json['contentLength']),
      writtenAt: serializer.fromJson<DateTime>(json['writtenAt']),
      visibleUntil: serializer.fromJson<DateTime?>(json['visibleUntil']),
      commentCount: serializer.fromJson<int>(json['commentCount']),
      score: serializer.fromJson<double>(json['score']),
      isReported: serializer.fromJson<bool>(json['isReported']),
      isAi: serializer.fromJson<bool>(json['isAi']),
      authorAiStyle: serializer.fromJson<String?>(json['authorAiStyle']),
      shouldArchive: serializer.fromJson<bool>(json['shouldArchive']),
      previousContent: serializer.fromJson<String?>(json['previousContent']),
      createdAt: serializer.fromJson<DateTime?>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      reactionTypeCountsJson: serializer.fromJson<String?>(
        json['reactionTypeCountsJson'],
      ),
      myReactionTypesJson: serializer.fromJson<String?>(
        json['myReactionTypesJson'],
      ),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'authUid': serializer.toJson<String>(authUid),
      'authorNickname': serializer.toJson<String>(authorNickname),
      'authorProfilePath': serializer.toJson<String?>(authorProfilePath),
      'authorCountryCode': serializer.toJson<String>(authorCountryCode),
      'content': serializer.toJson<String>(content),
      'contentStyleRangesJson': serializer.toJson<String?>(
        contentStyleRangesJson,
      ),
      'contentLength': serializer.toJson<int>(contentLength),
      'writtenAt': serializer.toJson<DateTime>(writtenAt),
      'visibleUntil': serializer.toJson<DateTime?>(visibleUntil),
      'commentCount': serializer.toJson<int>(commentCount),
      'score': serializer.toJson<double>(score),
      'isReported': serializer.toJson<bool>(isReported),
      'isAi': serializer.toJson<bool>(isAi),
      'authorAiStyle': serializer.toJson<String?>(authorAiStyle),
      'shouldArchive': serializer.toJson<bool>(shouldArchive),
      'previousContent': serializer.toJson<String?>(previousContent),
      'createdAt': serializer.toJson<DateTime?>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'reactionTypeCountsJson': serializer.toJson<String?>(
        reactionTypeCountsJson,
      ),
      'myReactionTypesJson': serializer.toJson<String?>(myReactionTypesJson),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  JournalEntryRow copyWith({
    String? id,
    String? authUid,
    String? authorNickname,
    Value<String?> authorProfilePath = const Value.absent(),
    String? authorCountryCode,
    String? content,
    Value<String?> contentStyleRangesJson = const Value.absent(),
    int? contentLength,
    DateTime? writtenAt,
    Value<DateTime?> visibleUntil = const Value.absent(),
    int? commentCount,
    double? score,
    bool? isReported,
    bool? isAi,
    Value<String?> authorAiStyle = const Value.absent(),
    bool? shouldArchive,
    Value<String?> previousContent = const Value.absent(),
    Value<DateTime?> createdAt = const Value.absent(),
    Value<DateTime?> updatedAt = const Value.absent(),
    Value<String?> reactionTypeCountsJson = const Value.absent(),
    Value<String?> myReactionTypesJson = const Value.absent(),
    DateTime? cachedAt,
  }) => JournalEntryRow(
    id: id ?? this.id,
    authUid: authUid ?? this.authUid,
    authorNickname: authorNickname ?? this.authorNickname,
    authorProfilePath: authorProfilePath.present
        ? authorProfilePath.value
        : this.authorProfilePath,
    authorCountryCode: authorCountryCode ?? this.authorCountryCode,
    content: content ?? this.content,
    contentStyleRangesJson: contentStyleRangesJson.present
        ? contentStyleRangesJson.value
        : this.contentStyleRangesJson,
    contentLength: contentLength ?? this.contentLength,
    writtenAt: writtenAt ?? this.writtenAt,
    visibleUntil: visibleUntil.present ? visibleUntil.value : this.visibleUntil,
    commentCount: commentCount ?? this.commentCount,
    score: score ?? this.score,
    isReported: isReported ?? this.isReported,
    isAi: isAi ?? this.isAi,
    authorAiStyle: authorAiStyle.present
        ? authorAiStyle.value
        : this.authorAiStyle,
    shouldArchive: shouldArchive ?? this.shouldArchive,
    previousContent: previousContent.present
        ? previousContent.value
        : this.previousContent,
    createdAt: createdAt.present ? createdAt.value : this.createdAt,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    reactionTypeCountsJson: reactionTypeCountsJson.present
        ? reactionTypeCountsJson.value
        : this.reactionTypeCountsJson,
    myReactionTypesJson: myReactionTypesJson.present
        ? myReactionTypesJson.value
        : this.myReactionTypesJson,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  JournalEntryRow copyWithCompanion(JournalEntriesCompanion data) {
    return JournalEntryRow(
      id: data.id.present ? data.id.value : this.id,
      authUid: data.authUid.present ? data.authUid.value : this.authUid,
      authorNickname: data.authorNickname.present
          ? data.authorNickname.value
          : this.authorNickname,
      authorProfilePath: data.authorProfilePath.present
          ? data.authorProfilePath.value
          : this.authorProfilePath,
      authorCountryCode: data.authorCountryCode.present
          ? data.authorCountryCode.value
          : this.authorCountryCode,
      content: data.content.present ? data.content.value : this.content,
      contentStyleRangesJson: data.contentStyleRangesJson.present
          ? data.contentStyleRangesJson.value
          : this.contentStyleRangesJson,
      contentLength: data.contentLength.present
          ? data.contentLength.value
          : this.contentLength,
      writtenAt: data.writtenAt.present ? data.writtenAt.value : this.writtenAt,
      visibleUntil: data.visibleUntil.present
          ? data.visibleUntil.value
          : this.visibleUntil,
      commentCount: data.commentCount.present
          ? data.commentCount.value
          : this.commentCount,
      score: data.score.present ? data.score.value : this.score,
      isReported: data.isReported.present
          ? data.isReported.value
          : this.isReported,
      isAi: data.isAi.present ? data.isAi.value : this.isAi,
      authorAiStyle: data.authorAiStyle.present
          ? data.authorAiStyle.value
          : this.authorAiStyle,
      shouldArchive: data.shouldArchive.present
          ? data.shouldArchive.value
          : this.shouldArchive,
      previousContent: data.previousContent.present
          ? data.previousContent.value
          : this.previousContent,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      reactionTypeCountsJson: data.reactionTypeCountsJson.present
          ? data.reactionTypeCountsJson.value
          : this.reactionTypeCountsJson,
      myReactionTypesJson: data.myReactionTypesJson.present
          ? data.myReactionTypesJson.value
          : this.myReactionTypesJson,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JournalEntryRow(')
          ..write('id: $id, ')
          ..write('authUid: $authUid, ')
          ..write('authorNickname: $authorNickname, ')
          ..write('authorProfilePath: $authorProfilePath, ')
          ..write('authorCountryCode: $authorCountryCode, ')
          ..write('content: $content, ')
          ..write('contentStyleRangesJson: $contentStyleRangesJson, ')
          ..write('contentLength: $contentLength, ')
          ..write('writtenAt: $writtenAt, ')
          ..write('visibleUntil: $visibleUntil, ')
          ..write('commentCount: $commentCount, ')
          ..write('score: $score, ')
          ..write('isReported: $isReported, ')
          ..write('isAi: $isAi, ')
          ..write('authorAiStyle: $authorAiStyle, ')
          ..write('shouldArchive: $shouldArchive, ')
          ..write('previousContent: $previousContent, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('reactionTypeCountsJson: $reactionTypeCountsJson, ')
          ..write('myReactionTypesJson: $myReactionTypesJson, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    authUid,
    authorNickname,
    authorProfilePath,
    authorCountryCode,
    content,
    contentStyleRangesJson,
    contentLength,
    writtenAt,
    visibleUntil,
    commentCount,
    score,
    isReported,
    isAi,
    authorAiStyle,
    shouldArchive,
    previousContent,
    createdAt,
    updatedAt,
    reactionTypeCountsJson,
    myReactionTypesJson,
    cachedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JournalEntryRow &&
          other.id == this.id &&
          other.authUid == this.authUid &&
          other.authorNickname == this.authorNickname &&
          other.authorProfilePath == this.authorProfilePath &&
          other.authorCountryCode == this.authorCountryCode &&
          other.content == this.content &&
          other.contentStyleRangesJson == this.contentStyleRangesJson &&
          other.contentLength == this.contentLength &&
          other.writtenAt == this.writtenAt &&
          other.visibleUntil == this.visibleUntil &&
          other.commentCount == this.commentCount &&
          other.score == this.score &&
          other.isReported == this.isReported &&
          other.isAi == this.isAi &&
          other.authorAiStyle == this.authorAiStyle &&
          other.shouldArchive == this.shouldArchive &&
          other.previousContent == this.previousContent &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.reactionTypeCountsJson == this.reactionTypeCountsJson &&
          other.myReactionTypesJson == this.myReactionTypesJson &&
          other.cachedAt == this.cachedAt);
}

class JournalEntriesCompanion extends UpdateCompanion<JournalEntryRow> {
  final Value<String> id;
  final Value<String> authUid;
  final Value<String> authorNickname;
  final Value<String?> authorProfilePath;
  final Value<String> authorCountryCode;
  final Value<String> content;
  final Value<String?> contentStyleRangesJson;
  final Value<int> contentLength;
  final Value<DateTime> writtenAt;
  final Value<DateTime?> visibleUntil;
  final Value<int> commentCount;
  final Value<double> score;
  final Value<bool> isReported;
  final Value<bool> isAi;
  final Value<String?> authorAiStyle;
  final Value<bool> shouldArchive;
  final Value<String?> previousContent;
  final Value<DateTime?> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<String?> reactionTypeCountsJson;
  final Value<String?> myReactionTypesJson;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const JournalEntriesCompanion({
    this.id = const Value.absent(),
    this.authUid = const Value.absent(),
    this.authorNickname = const Value.absent(),
    this.authorProfilePath = const Value.absent(),
    this.authorCountryCode = const Value.absent(),
    this.content = const Value.absent(),
    this.contentStyleRangesJson = const Value.absent(),
    this.contentLength = const Value.absent(),
    this.writtenAt = const Value.absent(),
    this.visibleUntil = const Value.absent(),
    this.commentCount = const Value.absent(),
    this.score = const Value.absent(),
    this.isReported = const Value.absent(),
    this.isAi = const Value.absent(),
    this.authorAiStyle = const Value.absent(),
    this.shouldArchive = const Value.absent(),
    this.previousContent = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.reactionTypeCountsJson = const Value.absent(),
    this.myReactionTypesJson = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  JournalEntriesCompanion.insert({
    required String id,
    required String authUid,
    this.authorNickname = const Value.absent(),
    this.authorProfilePath = const Value.absent(),
    this.authorCountryCode = const Value.absent(),
    this.content = const Value.absent(),
    this.contentStyleRangesJson = const Value.absent(),
    this.contentLength = const Value.absent(),
    required DateTime writtenAt,
    this.visibleUntil = const Value.absent(),
    this.commentCount = const Value.absent(),
    this.score = const Value.absent(),
    this.isReported = const Value.absent(),
    this.isAi = const Value.absent(),
    this.authorAiStyle = const Value.absent(),
    this.shouldArchive = const Value.absent(),
    this.previousContent = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.reactionTypeCountsJson = const Value.absent(),
    this.myReactionTypesJson = const Value.absent(),
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       authUid = Value(authUid),
       writtenAt = Value(writtenAt),
       cachedAt = Value(cachedAt);
  static Insertable<JournalEntryRow> custom({
    Expression<String>? id,
    Expression<String>? authUid,
    Expression<String>? authorNickname,
    Expression<String>? authorProfilePath,
    Expression<String>? authorCountryCode,
    Expression<String>? content,
    Expression<String>? contentStyleRangesJson,
    Expression<int>? contentLength,
    Expression<DateTime>? writtenAt,
    Expression<DateTime>? visibleUntil,
    Expression<int>? commentCount,
    Expression<double>? score,
    Expression<bool>? isReported,
    Expression<bool>? isAi,
    Expression<String>? authorAiStyle,
    Expression<bool>? shouldArchive,
    Expression<String>? previousContent,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? reactionTypeCountsJson,
    Expression<String>? myReactionTypesJson,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (authUid != null) 'auth_uid': authUid,
      if (authorNickname != null) 'author_nickname': authorNickname,
      if (authorProfilePath != null) 'author_profile_path': authorProfilePath,
      if (authorCountryCode != null) 'author_country_code': authorCountryCode,
      if (content != null) 'content': content,
      if (contentStyleRangesJson != null)
        'content_style_ranges_json': contentStyleRangesJson,
      if (contentLength != null) 'content_length': contentLength,
      if (writtenAt != null) 'written_at': writtenAt,
      if (visibleUntil != null) 'visible_until': visibleUntil,
      if (commentCount != null) 'comment_count': commentCount,
      if (score != null) 'score': score,
      if (isReported != null) 'is_reported': isReported,
      if (isAi != null) 'is_ai': isAi,
      if (authorAiStyle != null) 'author_ai_style': authorAiStyle,
      if (shouldArchive != null) 'should_archive': shouldArchive,
      if (previousContent != null) 'previous_content': previousContent,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (reactionTypeCountsJson != null)
        'reaction_type_counts_json': reactionTypeCountsJson,
      if (myReactionTypesJson != null)
        'my_reaction_types_json': myReactionTypesJson,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  JournalEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? authUid,
    Value<String>? authorNickname,
    Value<String?>? authorProfilePath,
    Value<String>? authorCountryCode,
    Value<String>? content,
    Value<String?>? contentStyleRangesJson,
    Value<int>? contentLength,
    Value<DateTime>? writtenAt,
    Value<DateTime?>? visibleUntil,
    Value<int>? commentCount,
    Value<double>? score,
    Value<bool>? isReported,
    Value<bool>? isAi,
    Value<String?>? authorAiStyle,
    Value<bool>? shouldArchive,
    Value<String?>? previousContent,
    Value<DateTime?>? createdAt,
    Value<DateTime?>? updatedAt,
    Value<String?>? reactionTypeCountsJson,
    Value<String?>? myReactionTypesJson,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return JournalEntriesCompanion(
      id: id ?? this.id,
      authUid: authUid ?? this.authUid,
      authorNickname: authorNickname ?? this.authorNickname,
      authorProfilePath: authorProfilePath ?? this.authorProfilePath,
      authorCountryCode: authorCountryCode ?? this.authorCountryCode,
      content: content ?? this.content,
      contentStyleRangesJson:
          contentStyleRangesJson ?? this.contentStyleRangesJson,
      contentLength: contentLength ?? this.contentLength,
      writtenAt: writtenAt ?? this.writtenAt,
      visibleUntil: visibleUntil ?? this.visibleUntil,
      commentCount: commentCount ?? this.commentCount,
      score: score ?? this.score,
      isReported: isReported ?? this.isReported,
      isAi: isAi ?? this.isAi,
      authorAiStyle: authorAiStyle ?? this.authorAiStyle,
      shouldArchive: shouldArchive ?? this.shouldArchive,
      previousContent: previousContent ?? this.previousContent,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      reactionTypeCountsJson:
          reactionTypeCountsJson ?? this.reactionTypeCountsJson,
      myReactionTypesJson: myReactionTypesJson ?? this.myReactionTypesJson,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (authUid.present) {
      map['auth_uid'] = Variable<String>(authUid.value);
    }
    if (authorNickname.present) {
      map['author_nickname'] = Variable<String>(authorNickname.value);
    }
    if (authorProfilePath.present) {
      map['author_profile_path'] = Variable<String>(authorProfilePath.value);
    }
    if (authorCountryCode.present) {
      map['author_country_code'] = Variable<String>(authorCountryCode.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (contentStyleRangesJson.present) {
      map['content_style_ranges_json'] = Variable<String>(
        contentStyleRangesJson.value,
      );
    }
    if (contentLength.present) {
      map['content_length'] = Variable<int>(contentLength.value);
    }
    if (writtenAt.present) {
      map['written_at'] = Variable<DateTime>(writtenAt.value);
    }
    if (visibleUntil.present) {
      map['visible_until'] = Variable<DateTime>(visibleUntil.value);
    }
    if (commentCount.present) {
      map['comment_count'] = Variable<int>(commentCount.value);
    }
    if (score.present) {
      map['score'] = Variable<double>(score.value);
    }
    if (isReported.present) {
      map['is_reported'] = Variable<bool>(isReported.value);
    }
    if (isAi.present) {
      map['is_ai'] = Variable<bool>(isAi.value);
    }
    if (authorAiStyle.present) {
      map['author_ai_style'] = Variable<String>(authorAiStyle.value);
    }
    if (shouldArchive.present) {
      map['should_archive'] = Variable<bool>(shouldArchive.value);
    }
    if (previousContent.present) {
      map['previous_content'] = Variable<String>(previousContent.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (reactionTypeCountsJson.present) {
      map['reaction_type_counts_json'] = Variable<String>(
        reactionTypeCountsJson.value,
      );
    }
    if (myReactionTypesJson.present) {
      map['my_reaction_types_json'] = Variable<String>(
        myReactionTypesJson.value,
      );
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JournalEntriesCompanion(')
          ..write('id: $id, ')
          ..write('authUid: $authUid, ')
          ..write('authorNickname: $authorNickname, ')
          ..write('authorProfilePath: $authorProfilePath, ')
          ..write('authorCountryCode: $authorCountryCode, ')
          ..write('content: $content, ')
          ..write('contentStyleRangesJson: $contentStyleRangesJson, ')
          ..write('contentLength: $contentLength, ')
          ..write('writtenAt: $writtenAt, ')
          ..write('visibleUntil: $visibleUntil, ')
          ..write('commentCount: $commentCount, ')
          ..write('score: $score, ')
          ..write('isReported: $isReported, ')
          ..write('isAi: $isAi, ')
          ..write('authorAiStyle: $authorAiStyle, ')
          ..write('shouldArchive: $shouldArchive, ')
          ..write('previousContent: $previousContent, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('reactionTypeCountsJson: $reactionTypeCountsJson, ')
          ..write('myReactionTypesJson: $myReactionTypesJson, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AiJournalDatesTable extends AiJournalDates
    with TableInfo<$AiJournalDatesTable, AiJournalDateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AiJournalDatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _aiUidMeta = const VerificationMeta('aiUid');
  @override
  late final GeneratedColumn<String> aiUid = GeneratedColumn<String>(
    'ai_uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _monthMeta = const VerificationMeta('month');
  @override
  late final GeneratedColumn<int> month = GeneratedColumn<int>(
    'month',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entryUpdatedAtMeta = const VerificationMeta(
    'entryUpdatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> entryUpdatedAt =
      GeneratedColumn<DateTime>(
        'entry_updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    aiUid,
    year,
    month,
    day,
    entryUpdatedAt,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ai_journal_dates';
  @override
  VerificationContext validateIntegrity(
    Insertable<AiJournalDateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('ai_uid')) {
      context.handle(
        _aiUidMeta,
        aiUid.isAcceptableOrUnknown(data['ai_uid']!, _aiUidMeta),
      );
    } else if (isInserting) {
      context.missing(_aiUidMeta);
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    } else if (isInserting) {
      context.missing(_yearMeta);
    }
    if (data.containsKey('month')) {
      context.handle(
        _monthMeta,
        month.isAcceptableOrUnknown(data['month']!, _monthMeta),
      );
    } else if (isInserting) {
      context.missing(_monthMeta);
    }
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('entry_updated_at')) {
      context.handle(
        _entryUpdatedAtMeta,
        entryUpdatedAt.isAcceptableOrUnknown(
          data['entry_updated_at']!,
          _entryUpdatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_entryUpdatedAtMeta);
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {aiUid, year, month, day};
  @override
  AiJournalDateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AiJournalDateRow(
      aiUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ai_uid'],
      )!,
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      )!,
      month: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}month'],
      )!,
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day'],
      )!,
      entryUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}entry_updated_at'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $AiJournalDatesTable createAlias(String alias) {
    return $AiJournalDatesTable(attachedDatabase, alias);
  }
}

class AiJournalDateRow extends DataClass
    implements Insertable<AiJournalDateRow> {
  final String aiUid;
  final int year;
  final int month;
  final int day;
  final DateTime entryUpdatedAt;
  final DateTime cachedAt;
  const AiJournalDateRow({
    required this.aiUid,
    required this.year,
    required this.month,
    required this.day,
    required this.entryUpdatedAt,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['ai_uid'] = Variable<String>(aiUid);
    map['year'] = Variable<int>(year);
    map['month'] = Variable<int>(month);
    map['day'] = Variable<int>(day);
    map['entry_updated_at'] = Variable<DateTime>(entryUpdatedAt);
    map['cached_at'] = Variable<DateTime>(cachedAt);
    return map;
  }

  AiJournalDatesCompanion toCompanion(bool nullToAbsent) {
    return AiJournalDatesCompanion(
      aiUid: Value(aiUid),
      year: Value(year),
      month: Value(month),
      day: Value(day),
      entryUpdatedAt: Value(entryUpdatedAt),
      cachedAt: Value(cachedAt),
    );
  }

  factory AiJournalDateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AiJournalDateRow(
      aiUid: serializer.fromJson<String>(json['aiUid']),
      year: serializer.fromJson<int>(json['year']),
      month: serializer.fromJson<int>(json['month']),
      day: serializer.fromJson<int>(json['day']),
      entryUpdatedAt: serializer.fromJson<DateTime>(json['entryUpdatedAt']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'aiUid': serializer.toJson<String>(aiUid),
      'year': serializer.toJson<int>(year),
      'month': serializer.toJson<int>(month),
      'day': serializer.toJson<int>(day),
      'entryUpdatedAt': serializer.toJson<DateTime>(entryUpdatedAt),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
    };
  }

  AiJournalDateRow copyWith({
    String? aiUid,
    int? year,
    int? month,
    int? day,
    DateTime? entryUpdatedAt,
    DateTime? cachedAt,
  }) => AiJournalDateRow(
    aiUid: aiUid ?? this.aiUid,
    year: year ?? this.year,
    month: month ?? this.month,
    day: day ?? this.day,
    entryUpdatedAt: entryUpdatedAt ?? this.entryUpdatedAt,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  AiJournalDateRow copyWithCompanion(AiJournalDatesCompanion data) {
    return AiJournalDateRow(
      aiUid: data.aiUid.present ? data.aiUid.value : this.aiUid,
      year: data.year.present ? data.year.value : this.year,
      month: data.month.present ? data.month.value : this.month,
      day: data.day.present ? data.day.value : this.day,
      entryUpdatedAt: data.entryUpdatedAt.present
          ? data.entryUpdatedAt.value
          : this.entryUpdatedAt,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AiJournalDateRow(')
          ..write('aiUid: $aiUid, ')
          ..write('year: $year, ')
          ..write('month: $month, ')
          ..write('day: $day, ')
          ..write('entryUpdatedAt: $entryUpdatedAt, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(aiUid, year, month, day, entryUpdatedAt, cachedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AiJournalDateRow &&
          other.aiUid == this.aiUid &&
          other.year == this.year &&
          other.month == this.month &&
          other.day == this.day &&
          other.entryUpdatedAt == this.entryUpdatedAt &&
          other.cachedAt == this.cachedAt);
}

class AiJournalDatesCompanion extends UpdateCompanion<AiJournalDateRow> {
  final Value<String> aiUid;
  final Value<int> year;
  final Value<int> month;
  final Value<int> day;
  final Value<DateTime> entryUpdatedAt;
  final Value<DateTime> cachedAt;
  final Value<int> rowid;
  const AiJournalDatesCompanion({
    this.aiUid = const Value.absent(),
    this.year = const Value.absent(),
    this.month = const Value.absent(),
    this.day = const Value.absent(),
    this.entryUpdatedAt = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AiJournalDatesCompanion.insert({
    required String aiUid,
    required int year,
    required int month,
    required int day,
    required DateTime entryUpdatedAt,
    required DateTime cachedAt,
    this.rowid = const Value.absent(),
  }) : aiUid = Value(aiUid),
       year = Value(year),
       month = Value(month),
       day = Value(day),
       entryUpdatedAt = Value(entryUpdatedAt),
       cachedAt = Value(cachedAt);
  static Insertable<AiJournalDateRow> custom({
    Expression<String>? aiUid,
    Expression<int>? year,
    Expression<int>? month,
    Expression<int>? day,
    Expression<DateTime>? entryUpdatedAt,
    Expression<DateTime>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (aiUid != null) 'ai_uid': aiUid,
      if (year != null) 'year': year,
      if (month != null) 'month': month,
      if (day != null) 'day': day,
      if (entryUpdatedAt != null) 'entry_updated_at': entryUpdatedAt,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AiJournalDatesCompanion copyWith({
    Value<String>? aiUid,
    Value<int>? year,
    Value<int>? month,
    Value<int>? day,
    Value<DateTime>? entryUpdatedAt,
    Value<DateTime>? cachedAt,
    Value<int>? rowid,
  }) {
    return AiJournalDatesCompanion(
      aiUid: aiUid ?? this.aiUid,
      year: year ?? this.year,
      month: month ?? this.month,
      day: day ?? this.day,
      entryUpdatedAt: entryUpdatedAt ?? this.entryUpdatedAt,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (aiUid.present) {
      map['ai_uid'] = Variable<String>(aiUid.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (month.present) {
      map['month'] = Variable<int>(month.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    if (entryUpdatedAt.present) {
      map['entry_updated_at'] = Variable<DateTime>(entryUpdatedAt.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AiJournalDatesCompanion(')
          ..write('aiUid: $aiUid, ')
          ..write('year: $year, ')
          ..write('month: $month, ')
          ..write('day: $day, ')
          ..write('entryUpdatedAt: $entryUpdatedAt, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PublicJournalIndexesTable extends PublicJournalIndexes
    with TableInfo<$PublicJournalIndexesTable, PublicJournalIndexRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PublicJournalIndexesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<String> entryId = GeneratedColumn<String>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentLengthMeta = const VerificationMeta(
    'contentLength',
  );
  @override
  late final GeneratedColumn<int> contentLength = GeneratedColumn<int>(
    'content_length',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _visibleUntilMeta = const VerificationMeta(
    'visibleUntil',
  );
  @override
  late final GeneratedColumn<DateTime> visibleUntil = GeneratedColumn<DateTime>(
    'visible_until',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<DateTime> cachedAt = GeneratedColumn<DateTime>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<double> position = GeneratedColumn<double>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    entryId,
    contentLength,
    visibleUntil,
    updatedAt,
    cachedAt,
    position,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'public_journal_indexes';
  @override
  VerificationContext validateIntegrity(
    Insertable<PublicJournalIndexRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('content_length')) {
      context.handle(
        _contentLengthMeta,
        contentLength.isAcceptableOrUnknown(
          data['content_length']!,
          _contentLengthMeta,
        ),
      );
    }
    if (data.containsKey('visible_until')) {
      context.handle(
        _visibleUntilMeta,
        visibleUntil.isAcceptableOrUnknown(
          data['visible_until']!,
          _visibleUntilMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {entryId};
  @override
  PublicJournalIndexRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PublicJournalIndexRow(
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entry_id'],
      )!,
      contentLength: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}content_length'],
      )!,
      visibleUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}visible_until'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}cached_at'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $PublicJournalIndexesTable createAlias(String alias) {
    return $PublicJournalIndexesTable(attachedDatabase, alias);
  }
}

class PublicJournalIndexRow extends DataClass
    implements Insertable<PublicJournalIndexRow> {
  final String entryId;
  final int contentLength;
  final DateTime? visibleUntil;
  final DateTime? updatedAt;
  final DateTime cachedAt;
  final double position;
  const PublicJournalIndexRow({
    required this.entryId,
    required this.contentLength,
    this.visibleUntil,
    this.updatedAt,
    required this.cachedAt,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['entry_id'] = Variable<String>(entryId);
    map['content_length'] = Variable<int>(contentLength);
    if (!nullToAbsent || visibleUntil != null) {
      map['visible_until'] = Variable<DateTime>(visibleUntil);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    map['cached_at'] = Variable<DateTime>(cachedAt);
    map['position'] = Variable<double>(position);
    return map;
  }

  PublicJournalIndexesCompanion toCompanion(bool nullToAbsent) {
    return PublicJournalIndexesCompanion(
      entryId: Value(entryId),
      contentLength: Value(contentLength),
      visibleUntil: visibleUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(visibleUntil),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      cachedAt: Value(cachedAt),
      position: Value(position),
    );
  }

  factory PublicJournalIndexRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PublicJournalIndexRow(
      entryId: serializer.fromJson<String>(json['entryId']),
      contentLength: serializer.fromJson<int>(json['contentLength']),
      visibleUntil: serializer.fromJson<DateTime?>(json['visibleUntil']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      cachedAt: serializer.fromJson<DateTime>(json['cachedAt']),
      position: serializer.fromJson<double>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'entryId': serializer.toJson<String>(entryId),
      'contentLength': serializer.toJson<int>(contentLength),
      'visibleUntil': serializer.toJson<DateTime?>(visibleUntil),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'cachedAt': serializer.toJson<DateTime>(cachedAt),
      'position': serializer.toJson<double>(position),
    };
  }

  PublicJournalIndexRow copyWith({
    String? entryId,
    int? contentLength,
    Value<DateTime?> visibleUntil = const Value.absent(),
    Value<DateTime?> updatedAt = const Value.absent(),
    DateTime? cachedAt,
    double? position,
  }) => PublicJournalIndexRow(
    entryId: entryId ?? this.entryId,
    contentLength: contentLength ?? this.contentLength,
    visibleUntil: visibleUntil.present ? visibleUntil.value : this.visibleUntil,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    cachedAt: cachedAt ?? this.cachedAt,
    position: position ?? this.position,
  );
  PublicJournalIndexRow copyWithCompanion(PublicJournalIndexesCompanion data) {
    return PublicJournalIndexRow(
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      contentLength: data.contentLength.present
          ? data.contentLength.value
          : this.contentLength,
      visibleUntil: data.visibleUntil.present
          ? data.visibleUntil.value
          : this.visibleUntil,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PublicJournalIndexRow(')
          ..write('entryId: $entryId, ')
          ..write('contentLength: $contentLength, ')
          ..write('visibleUntil: $visibleUntil, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    entryId,
    contentLength,
    visibleUntil,
    updatedAt,
    cachedAt,
    position,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PublicJournalIndexRow &&
          other.entryId == this.entryId &&
          other.contentLength == this.contentLength &&
          other.visibleUntil == this.visibleUntil &&
          other.updatedAt == this.updatedAt &&
          other.cachedAt == this.cachedAt &&
          other.position == this.position);
}

class PublicJournalIndexesCompanion
    extends UpdateCompanion<PublicJournalIndexRow> {
  final Value<String> entryId;
  final Value<int> contentLength;
  final Value<DateTime?> visibleUntil;
  final Value<DateTime?> updatedAt;
  final Value<DateTime> cachedAt;
  final Value<double> position;
  final Value<int> rowid;
  const PublicJournalIndexesCompanion({
    this.entryId = const Value.absent(),
    this.contentLength = const Value.absent(),
    this.visibleUntil = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PublicJournalIndexesCompanion.insert({
    required String entryId,
    this.contentLength = const Value.absent(),
    this.visibleUntil = const Value.absent(),
    this.updatedAt = const Value.absent(),
    required DateTime cachedAt,
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : entryId = Value(entryId),
       cachedAt = Value(cachedAt);
  static Insertable<PublicJournalIndexRow> custom({
    Expression<String>? entryId,
    Expression<int>? contentLength,
    Expression<DateTime>? visibleUntil,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? cachedAt,
    Expression<double>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (entryId != null) 'entry_id': entryId,
      if (contentLength != null) 'content_length': contentLength,
      if (visibleUntil != null) 'visible_until': visibleUntil,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PublicJournalIndexesCompanion copyWith({
    Value<String>? entryId,
    Value<int>? contentLength,
    Value<DateTime?>? visibleUntil,
    Value<DateTime?>? updatedAt,
    Value<DateTime>? cachedAt,
    Value<double>? position,
    Value<int>? rowid,
  }) {
    return PublicJournalIndexesCompanion(
      entryId: entryId ?? this.entryId,
      contentLength: contentLength ?? this.contentLength,
      visibleUntil: visibleUntil ?? this.visibleUntil,
      updatedAt: updatedAt ?? this.updatedAt,
      cachedAt: cachedAt ?? this.cachedAt,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (entryId.present) {
      map['entry_id'] = Variable<String>(entryId.value);
    }
    if (contentLength.present) {
      map['content_length'] = Variable<int>(contentLength.value);
    }
    if (visibleUntil.present) {
      map['visible_until'] = Variable<DateTime>(visibleUntil.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<DateTime>(cachedAt.value);
    }
    if (position.present) {
      map['position'] = Variable<double>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PublicJournalIndexesCompanion(')
          ..write('entryId: $entryId, ')
          ..write('contentLength: $contentLength, ')
          ..write('visibleUntil: $visibleUntil, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ProfilesTable profiles = $ProfilesTable(this);
  late final $JournalEntriesTable journalEntries = $JournalEntriesTable(this);
  late final $AiJournalDatesTable aiJournalDates = $AiJournalDatesTable(this);
  late final $PublicJournalIndexesTable publicJournalIndexes =
      $PublicJournalIndexesTable(this);
  late final Index idxProfilesIsAi = Index(
    'idx_profiles_is_ai',
    'CREATE INDEX idx_profiles_is_ai ON profiles (is_ai)',
  );
  late final Index idxJournalEntriesAuthUid = Index(
    'idx_journal_entries_auth_uid',
    'CREATE INDEX idx_journal_entries_auth_uid ON journal_entries (auth_uid)',
  );
  late final Index idxJournalEntriesWrittenAt = Index(
    'idx_journal_entries_written_at',
    'CREATE INDEX idx_journal_entries_written_at ON journal_entries (written_at)',
  );
  late final Index idxJournalEntriesVisibleUntil = Index(
    'idx_journal_entries_visible_until',
    'CREATE INDEX idx_journal_entries_visible_until ON journal_entries (visible_until)',
  );
  late final Index idxAiJournalDatesAiUid = Index(
    'idx_ai_journal_dates_ai_uid',
    'CREATE INDEX idx_ai_journal_dates_ai_uid ON ai_journal_dates (ai_uid)',
  );
  late final ProfilesDao profilesDao = ProfilesDao(this as AppDatabase);
  late final JournalEntriesDao journalEntriesDao = JournalEntriesDao(
    this as AppDatabase,
  );
  late final AiJournalDatesDao aiJournalDatesDao = AiJournalDatesDao(
    this as AppDatabase,
  );
  late final PublicJournalIndexesDao publicJournalIndexesDao =
      PublicJournalIndexesDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    profiles,
    journalEntries,
    aiJournalDates,
    publicJournalIndexes,
    idxProfilesIsAi,
    idxJournalEntriesAuthUid,
    idxJournalEntriesWrittenAt,
    idxJournalEntriesVisibleUntil,
    idxAiJournalDatesAiUid,
  ];
}

typedef $$ProfilesTableCreateCompanionBuilder =
    ProfilesCompanion Function({
      required String uid,
      Value<String> nickname,
      Value<String> countryCode,
      Value<String?> photoPath,
      Value<String?> bio,
      Value<String?> bioUs,
      Value<String?> bioJp,
      Value<String?> bioKr,
      Value<bool> isAi,
      Value<String?> aiStyle,
      Value<int> journalWrittenCount,
      Value<DateTime?> lastJournalWrittenAt,
      Value<int> version,
      Value<DateTime?> createdAt,
      Value<DateTime?> updatedAt,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$ProfilesTableUpdateCompanionBuilder =
    ProfilesCompanion Function({
      Value<String> uid,
      Value<String> nickname,
      Value<String> countryCode,
      Value<String?> photoPath,
      Value<String?> bio,
      Value<String?> bioUs,
      Value<String?> bioJp,
      Value<String?> bioKr,
      Value<bool> isAi,
      Value<String?> aiStyle,
      Value<int> journalWrittenCount,
      Value<DateTime?> lastJournalWrittenAt,
      Value<int> version,
      Value<DateTime?> createdAt,
      Value<DateTime?> updatedAt,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$ProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bio => $composableBuilder(
    column: $table.bio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bioUs => $composableBuilder(
    column: $table.bioUs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bioJp => $composableBuilder(
    column: $table.bioJp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bioKr => $composableBuilder(
    column: $table.bioKr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isAi => $composableBuilder(
    column: $table.isAi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aiStyle => $composableBuilder(
    column: $table.aiStyle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get journalWrittenCount => $composableBuilder(
    column: $table.journalWrittenCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastJournalWrittenAt => $composableBuilder(
    column: $table.lastJournalWrittenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get uid => $composableBuilder(
    column: $table.uid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nickname => $composableBuilder(
    column: $table.nickname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bio => $composableBuilder(
    column: $table.bio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bioUs => $composableBuilder(
    column: $table.bioUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bioJp => $composableBuilder(
    column: $table.bioJp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bioKr => $composableBuilder(
    column: $table.bioKr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isAi => $composableBuilder(
    column: $table.isAi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aiStyle => $composableBuilder(
    column: $table.aiStyle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get journalWrittenCount => $composableBuilder(
    column: $table.journalWrittenCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastJournalWrittenAt => $composableBuilder(
    column: $table.lastJournalWrittenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProfilesTable> {
  $$ProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get uid =>
      $composableBuilder(column: $table.uid, builder: (column) => column);

  GeneratedColumn<String> get nickname =>
      $composableBuilder(column: $table.nickname, builder: (column) => column);

  GeneratedColumn<String> get countryCode => $composableBuilder(
    column: $table.countryCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get photoPath =>
      $composableBuilder(column: $table.photoPath, builder: (column) => column);

  GeneratedColumn<String> get bio =>
      $composableBuilder(column: $table.bio, builder: (column) => column);

  GeneratedColumn<String> get bioUs =>
      $composableBuilder(column: $table.bioUs, builder: (column) => column);

  GeneratedColumn<String> get bioJp =>
      $composableBuilder(column: $table.bioJp, builder: (column) => column);

  GeneratedColumn<String> get bioKr =>
      $composableBuilder(column: $table.bioKr, builder: (column) => column);

  GeneratedColumn<bool> get isAi =>
      $composableBuilder(column: $table.isAi, builder: (column) => column);

  GeneratedColumn<String> get aiStyle =>
      $composableBuilder(column: $table.aiStyle, builder: (column) => column);

  GeneratedColumn<int> get journalWrittenCount => $composableBuilder(
    column: $table.journalWrittenCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastJournalWrittenAt => $composableBuilder(
    column: $table.lastJournalWrittenAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$ProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProfilesTable,
          ProfileRow,
          $$ProfilesTableFilterComposer,
          $$ProfilesTableOrderingComposer,
          $$ProfilesTableAnnotationComposer,
          $$ProfilesTableCreateCompanionBuilder,
          $$ProfilesTableUpdateCompanionBuilder,
          (
            ProfileRow,
            BaseReferences<_$AppDatabase, $ProfilesTable, ProfileRow>,
          ),
          ProfileRow,
          PrefetchHooks Function()
        > {
  $$ProfilesTableTableManager(_$AppDatabase db, $ProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> uid = const Value.absent(),
                Value<String> nickname = const Value.absent(),
                Value<String> countryCode = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<String?> bio = const Value.absent(),
                Value<String?> bioUs = const Value.absent(),
                Value<String?> bioJp = const Value.absent(),
                Value<String?> bioKr = const Value.absent(),
                Value<bool> isAi = const Value.absent(),
                Value<String?> aiStyle = const Value.absent(),
                Value<int> journalWrittenCount = const Value.absent(),
                Value<DateTime?> lastJournalWrittenAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfilesCompanion(
                uid: uid,
                nickname: nickname,
                countryCode: countryCode,
                photoPath: photoPath,
                bio: bio,
                bioUs: bioUs,
                bioJp: bioJp,
                bioKr: bioKr,
                isAi: isAi,
                aiStyle: aiStyle,
                journalWrittenCount: journalWrittenCount,
                lastJournalWrittenAt: lastJournalWrittenAt,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String uid,
                Value<String> nickname = const Value.absent(),
                Value<String> countryCode = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<String?> bio = const Value.absent(),
                Value<String?> bioUs = const Value.absent(),
                Value<String?> bioJp = const Value.absent(),
                Value<String?> bioKr = const Value.absent(),
                Value<bool> isAi = const Value.absent(),
                Value<String?> aiStyle = const Value.absent(),
                Value<int> journalWrittenCount = const Value.absent(),
                Value<DateTime?> lastJournalWrittenAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => ProfilesCompanion.insert(
                uid: uid,
                nickname: nickname,
                countryCode: countryCode,
                photoPath: photoPath,
                bio: bio,
                bioUs: bioUs,
                bioJp: bioJp,
                bioKr: bioKr,
                isAi: isAi,
                aiStyle: aiStyle,
                journalWrittenCount: journalWrittenCount,
                lastJournalWrittenAt: lastJournalWrittenAt,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProfilesTable,
      ProfileRow,
      $$ProfilesTableFilterComposer,
      $$ProfilesTableOrderingComposer,
      $$ProfilesTableAnnotationComposer,
      $$ProfilesTableCreateCompanionBuilder,
      $$ProfilesTableUpdateCompanionBuilder,
      (ProfileRow, BaseReferences<_$AppDatabase, $ProfilesTable, ProfileRow>),
      ProfileRow,
      PrefetchHooks Function()
    >;
typedef $$JournalEntriesTableCreateCompanionBuilder =
    JournalEntriesCompanion Function({
      required String id,
      required String authUid,
      Value<String> authorNickname,
      Value<String?> authorProfilePath,
      Value<String> authorCountryCode,
      Value<String> content,
      Value<String?> contentStyleRangesJson,
      Value<int> contentLength,
      required DateTime writtenAt,
      Value<DateTime?> visibleUntil,
      Value<int> commentCount,
      Value<double> score,
      Value<bool> isReported,
      Value<bool> isAi,
      Value<String?> authorAiStyle,
      Value<bool> shouldArchive,
      Value<String?> previousContent,
      Value<DateTime?> createdAt,
      Value<DateTime?> updatedAt,
      Value<String?> reactionTypeCountsJson,
      Value<String?> myReactionTypesJson,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$JournalEntriesTableUpdateCompanionBuilder =
    JournalEntriesCompanion Function({
      Value<String> id,
      Value<String> authUid,
      Value<String> authorNickname,
      Value<String?> authorProfilePath,
      Value<String> authorCountryCode,
      Value<String> content,
      Value<String?> contentStyleRangesJson,
      Value<int> contentLength,
      Value<DateTime> writtenAt,
      Value<DateTime?> visibleUntil,
      Value<int> commentCount,
      Value<double> score,
      Value<bool> isReported,
      Value<bool> isAi,
      Value<String?> authorAiStyle,
      Value<bool> shouldArchive,
      Value<String?> previousContent,
      Value<DateTime?> createdAt,
      Value<DateTime?> updatedAt,
      Value<String?> reactionTypeCountsJson,
      Value<String?> myReactionTypesJson,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$JournalEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $JournalEntriesTable> {
  $$JournalEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authUid => $composableBuilder(
    column: $table.authUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorNickname => $composableBuilder(
    column: $table.authorNickname,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorProfilePath => $composableBuilder(
    column: $table.authorProfilePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorCountryCode => $composableBuilder(
    column: $table.authorCountryCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentStyleRangesJson => $composableBuilder(
    column: $table.contentStyleRangesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contentLength => $composableBuilder(
    column: $table.contentLength,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get writtenAt => $composableBuilder(
    column: $table.writtenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get visibleUntil => $composableBuilder(
    column: $table.visibleUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get commentCount => $composableBuilder(
    column: $table.commentCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isReported => $composableBuilder(
    column: $table.isReported,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isAi => $composableBuilder(
    column: $table.isAi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorAiStyle => $composableBuilder(
    column: $table.authorAiStyle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get shouldArchive => $composableBuilder(
    column: $table.shouldArchive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previousContent => $composableBuilder(
    column: $table.previousContent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reactionTypeCountsJson => $composableBuilder(
    column: $table.reactionTypeCountsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get myReactionTypesJson => $composableBuilder(
    column: $table.myReactionTypesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$JournalEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $JournalEntriesTable> {
  $$JournalEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authUid => $composableBuilder(
    column: $table.authUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorNickname => $composableBuilder(
    column: $table.authorNickname,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorProfilePath => $composableBuilder(
    column: $table.authorProfilePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorCountryCode => $composableBuilder(
    column: $table.authorCountryCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentStyleRangesJson => $composableBuilder(
    column: $table.contentStyleRangesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contentLength => $composableBuilder(
    column: $table.contentLength,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get writtenAt => $composableBuilder(
    column: $table.writtenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get visibleUntil => $composableBuilder(
    column: $table.visibleUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get commentCount => $composableBuilder(
    column: $table.commentCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get score => $composableBuilder(
    column: $table.score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isReported => $composableBuilder(
    column: $table.isReported,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isAi => $composableBuilder(
    column: $table.isAi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorAiStyle => $composableBuilder(
    column: $table.authorAiStyle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get shouldArchive => $composableBuilder(
    column: $table.shouldArchive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previousContent => $composableBuilder(
    column: $table.previousContent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reactionTypeCountsJson => $composableBuilder(
    column: $table.reactionTypeCountsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get myReactionTypesJson => $composableBuilder(
    column: $table.myReactionTypesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$JournalEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $JournalEntriesTable> {
  $$JournalEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get authUid =>
      $composableBuilder(column: $table.authUid, builder: (column) => column);

  GeneratedColumn<String> get authorNickname => $composableBuilder(
    column: $table.authorNickname,
    builder: (column) => column,
  );

  GeneratedColumn<String> get authorProfilePath => $composableBuilder(
    column: $table.authorProfilePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get authorCountryCode => $composableBuilder(
    column: $table.authorCountryCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get contentStyleRangesJson => $composableBuilder(
    column: $table.contentStyleRangesJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get contentLength => $composableBuilder(
    column: $table.contentLength,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get writtenAt =>
      $composableBuilder(column: $table.writtenAt, builder: (column) => column);

  GeneratedColumn<DateTime> get visibleUntil => $composableBuilder(
    column: $table.visibleUntil,
    builder: (column) => column,
  );

  GeneratedColumn<int> get commentCount => $composableBuilder(
    column: $table.commentCount,
    builder: (column) => column,
  );

  GeneratedColumn<double> get score =>
      $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<bool> get isReported => $composableBuilder(
    column: $table.isReported,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isAi =>
      $composableBuilder(column: $table.isAi, builder: (column) => column);

  GeneratedColumn<String> get authorAiStyle => $composableBuilder(
    column: $table.authorAiStyle,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get shouldArchive => $composableBuilder(
    column: $table.shouldArchive,
    builder: (column) => column,
  );

  GeneratedColumn<String> get previousContent => $composableBuilder(
    column: $table.previousContent,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get reactionTypeCountsJson => $composableBuilder(
    column: $table.reactionTypeCountsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get myReactionTypesJson => $composableBuilder(
    column: $table.myReactionTypesJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$JournalEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $JournalEntriesTable,
          JournalEntryRow,
          $$JournalEntriesTableFilterComposer,
          $$JournalEntriesTableOrderingComposer,
          $$JournalEntriesTableAnnotationComposer,
          $$JournalEntriesTableCreateCompanionBuilder,
          $$JournalEntriesTableUpdateCompanionBuilder,
          (
            JournalEntryRow,
            BaseReferences<
              _$AppDatabase,
              $JournalEntriesTable,
              JournalEntryRow
            >,
          ),
          JournalEntryRow,
          PrefetchHooks Function()
        > {
  $$JournalEntriesTableTableManager(
    _$AppDatabase db,
    $JournalEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JournalEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$JournalEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JournalEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> authUid = const Value.absent(),
                Value<String> authorNickname = const Value.absent(),
                Value<String?> authorProfilePath = const Value.absent(),
                Value<String> authorCountryCode = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String?> contentStyleRangesJson = const Value.absent(),
                Value<int> contentLength = const Value.absent(),
                Value<DateTime> writtenAt = const Value.absent(),
                Value<DateTime?> visibleUntil = const Value.absent(),
                Value<int> commentCount = const Value.absent(),
                Value<double> score = const Value.absent(),
                Value<bool> isReported = const Value.absent(),
                Value<bool> isAi = const Value.absent(),
                Value<String?> authorAiStyle = const Value.absent(),
                Value<bool> shouldArchive = const Value.absent(),
                Value<String?> previousContent = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<String?> reactionTypeCountsJson = const Value.absent(),
                Value<String?> myReactionTypesJson = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => JournalEntriesCompanion(
                id: id,
                authUid: authUid,
                authorNickname: authorNickname,
                authorProfilePath: authorProfilePath,
                authorCountryCode: authorCountryCode,
                content: content,
                contentStyleRangesJson: contentStyleRangesJson,
                contentLength: contentLength,
                writtenAt: writtenAt,
                visibleUntil: visibleUntil,
                commentCount: commentCount,
                score: score,
                isReported: isReported,
                isAi: isAi,
                authorAiStyle: authorAiStyle,
                shouldArchive: shouldArchive,
                previousContent: previousContent,
                createdAt: createdAt,
                updatedAt: updatedAt,
                reactionTypeCountsJson: reactionTypeCountsJson,
                myReactionTypesJson: myReactionTypesJson,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String authUid,
                Value<String> authorNickname = const Value.absent(),
                Value<String?> authorProfilePath = const Value.absent(),
                Value<String> authorCountryCode = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String?> contentStyleRangesJson = const Value.absent(),
                Value<int> contentLength = const Value.absent(),
                required DateTime writtenAt,
                Value<DateTime?> visibleUntil = const Value.absent(),
                Value<int> commentCount = const Value.absent(),
                Value<double> score = const Value.absent(),
                Value<bool> isReported = const Value.absent(),
                Value<bool> isAi = const Value.absent(),
                Value<String?> authorAiStyle = const Value.absent(),
                Value<bool> shouldArchive = const Value.absent(),
                Value<String?> previousContent = const Value.absent(),
                Value<DateTime?> createdAt = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<String?> reactionTypeCountsJson = const Value.absent(),
                Value<String?> myReactionTypesJson = const Value.absent(),
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => JournalEntriesCompanion.insert(
                id: id,
                authUid: authUid,
                authorNickname: authorNickname,
                authorProfilePath: authorProfilePath,
                authorCountryCode: authorCountryCode,
                content: content,
                contentStyleRangesJson: contentStyleRangesJson,
                contentLength: contentLength,
                writtenAt: writtenAt,
                visibleUntil: visibleUntil,
                commentCount: commentCount,
                score: score,
                isReported: isReported,
                isAi: isAi,
                authorAiStyle: authorAiStyle,
                shouldArchive: shouldArchive,
                previousContent: previousContent,
                createdAt: createdAt,
                updatedAt: updatedAt,
                reactionTypeCountsJson: reactionTypeCountsJson,
                myReactionTypesJson: myReactionTypesJson,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$JournalEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $JournalEntriesTable,
      JournalEntryRow,
      $$JournalEntriesTableFilterComposer,
      $$JournalEntriesTableOrderingComposer,
      $$JournalEntriesTableAnnotationComposer,
      $$JournalEntriesTableCreateCompanionBuilder,
      $$JournalEntriesTableUpdateCompanionBuilder,
      (
        JournalEntryRow,
        BaseReferences<_$AppDatabase, $JournalEntriesTable, JournalEntryRow>,
      ),
      JournalEntryRow,
      PrefetchHooks Function()
    >;
typedef $$AiJournalDatesTableCreateCompanionBuilder =
    AiJournalDatesCompanion Function({
      required String aiUid,
      required int year,
      required int month,
      required int day,
      required DateTime entryUpdatedAt,
      required DateTime cachedAt,
      Value<int> rowid,
    });
typedef $$AiJournalDatesTableUpdateCompanionBuilder =
    AiJournalDatesCompanion Function({
      Value<String> aiUid,
      Value<int> year,
      Value<int> month,
      Value<int> day,
      Value<DateTime> entryUpdatedAt,
      Value<DateTime> cachedAt,
      Value<int> rowid,
    });

class $$AiJournalDatesTableFilterComposer
    extends Composer<_$AppDatabase, $AiJournalDatesTable> {
  $$AiJournalDatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get aiUid => $composableBuilder(
    column: $table.aiUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get entryUpdatedAt => $composableBuilder(
    column: $table.entryUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AiJournalDatesTableOrderingComposer
    extends Composer<_$AppDatabase, $AiJournalDatesTable> {
  $$AiJournalDatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get aiUid => $composableBuilder(
    column: $table.aiUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get month => $composableBuilder(
    column: $table.month,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get entryUpdatedAt => $composableBuilder(
    column: $table.entryUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AiJournalDatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AiJournalDatesTable> {
  $$AiJournalDatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get aiUid =>
      $composableBuilder(column: $table.aiUid, builder: (column) => column);

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<int> get month =>
      $composableBuilder(column: $table.month, builder: (column) => column);

  GeneratedColumn<int> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<DateTime> get entryUpdatedAt => $composableBuilder(
    column: $table.entryUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$AiJournalDatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AiJournalDatesTable,
          AiJournalDateRow,
          $$AiJournalDatesTableFilterComposer,
          $$AiJournalDatesTableOrderingComposer,
          $$AiJournalDatesTableAnnotationComposer,
          $$AiJournalDatesTableCreateCompanionBuilder,
          $$AiJournalDatesTableUpdateCompanionBuilder,
          (
            AiJournalDateRow,
            BaseReferences<
              _$AppDatabase,
              $AiJournalDatesTable,
              AiJournalDateRow
            >,
          ),
          AiJournalDateRow,
          PrefetchHooks Function()
        > {
  $$AiJournalDatesTableTableManager(
    _$AppDatabase db,
    $AiJournalDatesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AiJournalDatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AiJournalDatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AiJournalDatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> aiUid = const Value.absent(),
                Value<int> year = const Value.absent(),
                Value<int> month = const Value.absent(),
                Value<int> day = const Value.absent(),
                Value<DateTime> entryUpdatedAt = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AiJournalDatesCompanion(
                aiUid: aiUid,
                year: year,
                month: month,
                day: day,
                entryUpdatedAt: entryUpdatedAt,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String aiUid,
                required int year,
                required int month,
                required int day,
                required DateTime entryUpdatedAt,
                required DateTime cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => AiJournalDatesCompanion.insert(
                aiUid: aiUid,
                year: year,
                month: month,
                day: day,
                entryUpdatedAt: entryUpdatedAt,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AiJournalDatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AiJournalDatesTable,
      AiJournalDateRow,
      $$AiJournalDatesTableFilterComposer,
      $$AiJournalDatesTableOrderingComposer,
      $$AiJournalDatesTableAnnotationComposer,
      $$AiJournalDatesTableCreateCompanionBuilder,
      $$AiJournalDatesTableUpdateCompanionBuilder,
      (
        AiJournalDateRow,
        BaseReferences<_$AppDatabase, $AiJournalDatesTable, AiJournalDateRow>,
      ),
      AiJournalDateRow,
      PrefetchHooks Function()
    >;
typedef $$PublicJournalIndexesTableCreateCompanionBuilder =
    PublicJournalIndexesCompanion Function({
      required String entryId,
      Value<int> contentLength,
      Value<DateTime?> visibleUntil,
      Value<DateTime?> updatedAt,
      required DateTime cachedAt,
      Value<double> position,
      Value<int> rowid,
    });
typedef $$PublicJournalIndexesTableUpdateCompanionBuilder =
    PublicJournalIndexesCompanion Function({
      Value<String> entryId,
      Value<int> contentLength,
      Value<DateTime?> visibleUntil,
      Value<DateTime?> updatedAt,
      Value<DateTime> cachedAt,
      Value<double> position,
      Value<int> rowid,
    });

class $$PublicJournalIndexesTableFilterComposer
    extends Composer<_$AppDatabase, $PublicJournalIndexesTable> {
  $$PublicJournalIndexesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contentLength => $composableBuilder(
    column: $table.contentLength,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get visibleUntil => $composableBuilder(
    column: $table.visibleUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PublicJournalIndexesTableOrderingComposer
    extends Composer<_$AppDatabase, $PublicJournalIndexesTable> {
  $$PublicJournalIndexesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get entryId => $composableBuilder(
    column: $table.entryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contentLength => $composableBuilder(
    column: $table.contentLength,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get visibleUntil => $composableBuilder(
    column: $table.visibleUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PublicJournalIndexesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PublicJournalIndexesTable> {
  $$PublicJournalIndexesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get entryId =>
      $composableBuilder(column: $table.entryId, builder: (column) => column);

  GeneratedColumn<int> get contentLength => $composableBuilder(
    column: $table.contentLength,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get visibleUntil => $composableBuilder(
    column: $table.visibleUntil,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);

  GeneratedColumn<double> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $$PublicJournalIndexesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PublicJournalIndexesTable,
          PublicJournalIndexRow,
          $$PublicJournalIndexesTableFilterComposer,
          $$PublicJournalIndexesTableOrderingComposer,
          $$PublicJournalIndexesTableAnnotationComposer,
          $$PublicJournalIndexesTableCreateCompanionBuilder,
          $$PublicJournalIndexesTableUpdateCompanionBuilder,
          (
            PublicJournalIndexRow,
            BaseReferences<
              _$AppDatabase,
              $PublicJournalIndexesTable,
              PublicJournalIndexRow
            >,
          ),
          PublicJournalIndexRow,
          PrefetchHooks Function()
        > {
  $$PublicJournalIndexesTableTableManager(
    _$AppDatabase db,
    $PublicJournalIndexesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PublicJournalIndexesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PublicJournalIndexesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PublicJournalIndexesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> entryId = const Value.absent(),
                Value<int> contentLength = const Value.absent(),
                Value<DateTime?> visibleUntil = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<DateTime> cachedAt = const Value.absent(),
                Value<double> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PublicJournalIndexesCompanion(
                entryId: entryId,
                contentLength: contentLength,
                visibleUntil: visibleUntil,
                updatedAt: updatedAt,
                cachedAt: cachedAt,
                position: position,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String entryId,
                Value<int> contentLength = const Value.absent(),
                Value<DateTime?> visibleUntil = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                required DateTime cachedAt,
                Value<double> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PublicJournalIndexesCompanion.insert(
                entryId: entryId,
                contentLength: contentLength,
                visibleUntil: visibleUntil,
                updatedAt: updatedAt,
                cachedAt: cachedAt,
                position: position,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PublicJournalIndexesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PublicJournalIndexesTable,
      PublicJournalIndexRow,
      $$PublicJournalIndexesTableFilterComposer,
      $$PublicJournalIndexesTableOrderingComposer,
      $$PublicJournalIndexesTableAnnotationComposer,
      $$PublicJournalIndexesTableCreateCompanionBuilder,
      $$PublicJournalIndexesTableUpdateCompanionBuilder,
      (
        PublicJournalIndexRow,
        BaseReferences<
          _$AppDatabase,
          $PublicJournalIndexesTable,
          PublicJournalIndexRow
        >,
      ),
      PublicJournalIndexRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ProfilesTableTableManager get profiles =>
      $$ProfilesTableTableManager(_db, _db.profiles);
  $$JournalEntriesTableTableManager get journalEntries =>
      $$JournalEntriesTableTableManager(_db, _db.journalEntries);
  $$AiJournalDatesTableTableManager get aiJournalDates =>
      $$AiJournalDatesTableTableManager(_db, _db.aiJournalDates);
  $$PublicJournalIndexesTableTableManager get publicJournalIndexes =>
      $$PublicJournalIndexesTableTableManager(_db, _db.publicJournalIndexes);
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CachedFieldsTable extends CachedFields
    with TableInfo<$CachedFieldsTable, CachedFieldRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedFieldsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cityMeta = const VerificationMeta('city');
  @override
  late final GeneratedColumn<String> city = GeneratedColumn<String>(
    'city',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sportMeta = const VerificationMeta('sport');
  @override
  late final GeneratedColumn<String> sport = GeneratedColumn<String>(
    'sport',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _listedMeta = const VerificationMeta('listed');
  @override
  late final GeneratedColumn<bool> listed = GeneratedColumn<bool>(
    'listed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("listed" IN (0, 1))',
    ),
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, city, sport, listed, json];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_fields';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedFieldRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('city')) {
      context.handle(
        _cityMeta,
        city.isAcceptableOrUnknown(data['city']!, _cityMeta),
      );
    } else if (isInserting) {
      context.missing(_cityMeta);
    }
    if (data.containsKey('sport')) {
      context.handle(
        _sportMeta,
        sport.isAcceptableOrUnknown(data['sport']!, _sportMeta),
      );
    } else if (isInserting) {
      context.missing(_sportMeta);
    }
    if (data.containsKey('listed')) {
      context.handle(
        _listedMeta,
        listed.isAcceptableOrUnknown(data['listed']!, _listedMeta),
      );
    } else if (isInserting) {
      context.missing(_listedMeta);
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedFieldRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedFieldRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      city: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}city'],
      )!,
      sport: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sport'],
      )!,
      listed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}listed'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
    );
  }

  @override
  $CachedFieldsTable createAlias(String alias) {
    return $CachedFieldsTable(attachedDatabase, alias);
  }
}

class CachedFieldRow extends DataClass implements Insertable<CachedFieldRow> {
  final int id;
  final String name;
  final String city;
  final String sport;

  /// Teren iz poslednjeg osvežavanja liste; ostali su otvoreni detalji.
  final bool listed;
  final String json;
  const CachedFieldRow({
    required this.id,
    required this.name,
    required this.city,
    required this.sport,
    required this.listed,
    required this.json,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['city'] = Variable<String>(city);
    map['sport'] = Variable<String>(sport);
    map['listed'] = Variable<bool>(listed);
    map['json'] = Variable<String>(json);
    return map;
  }

  CachedFieldsCompanion toCompanion(bool nullToAbsent) {
    return CachedFieldsCompanion(
      id: Value(id),
      name: Value(name),
      city: Value(city),
      sport: Value(sport),
      listed: Value(listed),
      json: Value(json),
    );
  }

  factory CachedFieldRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedFieldRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      city: serializer.fromJson<String>(json['city']),
      sport: serializer.fromJson<String>(json['sport']),
      listed: serializer.fromJson<bool>(json['listed']),
      json: serializer.fromJson<String>(json['json']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'city': serializer.toJson<String>(city),
      'sport': serializer.toJson<String>(sport),
      'listed': serializer.toJson<bool>(listed),
      'json': serializer.toJson<String>(json),
    };
  }

  CachedFieldRow copyWith({
    int? id,
    String? name,
    String? city,
    String? sport,
    bool? listed,
    String? json,
  }) => CachedFieldRow(
    id: id ?? this.id,
    name: name ?? this.name,
    city: city ?? this.city,
    sport: sport ?? this.sport,
    listed: listed ?? this.listed,
    json: json ?? this.json,
  );
  CachedFieldRow copyWithCompanion(CachedFieldsCompanion data) {
    return CachedFieldRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      city: data.city.present ? data.city.value : this.city,
      sport: data.sport.present ? data.sport.value : this.sport,
      listed: data.listed.present ? data.listed.value : this.listed,
      json: data.json.present ? data.json.value : this.json,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedFieldRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('city: $city, ')
          ..write('sport: $sport, ')
          ..write('listed: $listed, ')
          ..write('json: $json')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, city, sport, listed, json);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedFieldRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.city == this.city &&
          other.sport == this.sport &&
          other.listed == this.listed &&
          other.json == this.json);
}

class CachedFieldsCompanion extends UpdateCompanion<CachedFieldRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> city;
  final Value<String> sport;
  final Value<bool> listed;
  final Value<String> json;
  const CachedFieldsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.city = const Value.absent(),
    this.sport = const Value.absent(),
    this.listed = const Value.absent(),
    this.json = const Value.absent(),
  });
  CachedFieldsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String city,
    required String sport,
    required bool listed,
    required String json,
  }) : name = Value(name),
       city = Value(city),
       sport = Value(sport),
       listed = Value(listed),
       json = Value(json);
  static Insertable<CachedFieldRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? city,
    Expression<String>? sport,
    Expression<bool>? listed,
    Expression<String>? json,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (city != null) 'city': city,
      if (sport != null) 'sport': sport,
      if (listed != null) 'listed': listed,
      if (json != null) 'json': json,
    });
  }

  CachedFieldsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? city,
    Value<String>? sport,
    Value<bool>? listed,
    Value<String>? json,
  }) {
    return CachedFieldsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      city: city ?? this.city,
      sport: sport ?? this.sport,
      listed: listed ?? this.listed,
      json: json ?? this.json,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (city.present) {
      map['city'] = Variable<String>(city.value);
    }
    if (sport.present) {
      map['sport'] = Variable<String>(sport.value);
    }
    if (listed.present) {
      map['listed'] = Variable<bool>(listed.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedFieldsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('city: $city, ')
          ..write('sport: $sport, ')
          ..write('listed: $listed, ')
          ..write('json: $json')
          ..write(')'))
        .toString();
  }
}

class $CachedReservationsTable extends CachedReservations
    with TableInfo<$CachedReservationsTable, CachedReservationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedReservationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fieldIdMeta = const VerificationMeta(
    'fieldId',
  );
  @override
  late final GeneratedColumn<int> fieldId = GeneratedColumn<int>(
    'field_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startTimeMeta = const VerificationMeta(
    'startTime',
  );
  @override
  late final GeneratedColumn<DateTime> startTime = GeneratedColumn<DateTime>(
    'start_time',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    fieldId,
    status,
    startTime,
    json,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_reservations';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedReservationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('field_id')) {
      context.handle(
        _fieldIdMeta,
        fieldId.isAcceptableOrUnknown(data['field_id']!, _fieldIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('start_time')) {
      context.handle(
        _startTimeMeta,
        startTime.isAcceptableOrUnknown(data['start_time']!, _startTimeMeta),
      );
    } else if (isInserting) {
      context.missing(_startTimeMeta);
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedReservationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedReservationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      fieldId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}field_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      startTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_time'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
    );
  }

  @override
  $CachedReservationsTable createAlias(String alias) {
    return $CachedReservationsTable(attachedDatabase, alias);
  }
}

class CachedReservationRow extends DataClass
    implements Insertable<CachedReservationRow> {
  final int id;
  final int userId;
  final int fieldId;

  /// Kod stanja iz ugovora (`pending`, `confirmed`...).
  final String status;
  final DateTime startTime;
  final String json;
  const CachedReservationRow({
    required this.id,
    required this.userId,
    required this.fieldId,
    required this.status,
    required this.startTime,
    required this.json,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_id'] = Variable<int>(userId);
    map['field_id'] = Variable<int>(fieldId);
    map['status'] = Variable<String>(status);
    map['start_time'] = Variable<DateTime>(startTime);
    map['json'] = Variable<String>(json);
    return map;
  }

  CachedReservationsCompanion toCompanion(bool nullToAbsent) {
    return CachedReservationsCompanion(
      id: Value(id),
      userId: Value(userId),
      fieldId: Value(fieldId),
      status: Value(status),
      startTime: Value(startTime),
      json: Value(json),
    );
  }

  factory CachedReservationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedReservationRow(
      id: serializer.fromJson<int>(json['id']),
      userId: serializer.fromJson<int>(json['userId']),
      fieldId: serializer.fromJson<int>(json['fieldId']),
      status: serializer.fromJson<String>(json['status']),
      startTime: serializer.fromJson<DateTime>(json['startTime']),
      json: serializer.fromJson<String>(json['json']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userId': serializer.toJson<int>(userId),
      'fieldId': serializer.toJson<int>(fieldId),
      'status': serializer.toJson<String>(status),
      'startTime': serializer.toJson<DateTime>(startTime),
      'json': serializer.toJson<String>(json),
    };
  }

  CachedReservationRow copyWith({
    int? id,
    int? userId,
    int? fieldId,
    String? status,
    DateTime? startTime,
    String? json,
  }) => CachedReservationRow(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    fieldId: fieldId ?? this.fieldId,
    status: status ?? this.status,
    startTime: startTime ?? this.startTime,
    json: json ?? this.json,
  );
  CachedReservationRow copyWithCompanion(CachedReservationsCompanion data) {
    return CachedReservationRow(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      fieldId: data.fieldId.present ? data.fieldId.value : this.fieldId,
      status: data.status.present ? data.status.value : this.status,
      startTime: data.startTime.present ? data.startTime.value : this.startTime,
      json: data.json.present ? data.json.value : this.json,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedReservationRow(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('fieldId: $fieldId, ')
          ..write('status: $status, ')
          ..write('startTime: $startTime, ')
          ..write('json: $json')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, userId, fieldId, status, startTime, json);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedReservationRow &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.fieldId == this.fieldId &&
          other.status == this.status &&
          other.startTime == this.startTime &&
          other.json == this.json);
}

class CachedReservationsCompanion
    extends UpdateCompanion<CachedReservationRow> {
  final Value<int> id;
  final Value<int> userId;
  final Value<int> fieldId;
  final Value<String> status;
  final Value<DateTime> startTime;
  final Value<String> json;
  const CachedReservationsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.fieldId = const Value.absent(),
    this.status = const Value.absent(),
    this.startTime = const Value.absent(),
    this.json = const Value.absent(),
  });
  CachedReservationsCompanion.insert({
    this.id = const Value.absent(),
    required int userId,
    required int fieldId,
    required String status,
    required DateTime startTime,
    required String json,
  }) : userId = Value(userId),
       fieldId = Value(fieldId),
       status = Value(status),
       startTime = Value(startTime),
       json = Value(json);
  static Insertable<CachedReservationRow> custom({
    Expression<int>? id,
    Expression<int>? userId,
    Expression<int>? fieldId,
    Expression<String>? status,
    Expression<DateTime>? startTime,
    Expression<String>? json,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (fieldId != null) 'field_id': fieldId,
      if (status != null) 'status': status,
      if (startTime != null) 'start_time': startTime,
      if (json != null) 'json': json,
    });
  }

  CachedReservationsCompanion copyWith({
    Value<int>? id,
    Value<int>? userId,
    Value<int>? fieldId,
    Value<String>? status,
    Value<DateTime>? startTime,
    Value<String>? json,
  }) {
    return CachedReservationsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      fieldId: fieldId ?? this.fieldId,
      status: status ?? this.status,
      startTime: startTime ?? this.startTime,
      json: json ?? this.json,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (fieldId.present) {
      map['field_id'] = Variable<int>(fieldId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (startTime.present) {
      map['start_time'] = Variable<DateTime>(startTime.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedReservationsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('fieldId: $fieldId, ')
          ..write('status: $status, ')
          ..write('startTime: $startTime, ')
          ..write('json: $json')
          ..write(')'))
        .toString();
  }
}

class $FavoriteFieldsTable extends FavoriteFields
    with TableInfo<$FavoriteFieldsTable, FavoriteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FavoriteFieldsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fieldIdMeta = const VerificationMeta(
    'fieldId',
  );
  @override
  late final GeneratedColumn<int> fieldId = GeneratedColumn<int>(
    'field_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [userId, fieldId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'favorite_fields';
  @override
  VerificationContext validateIntegrity(
    Insertable<FavoriteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('field_id')) {
      context.handle(
        _fieldIdMeta,
        fieldId.isAcceptableOrUnknown(data['field_id']!, _fieldIdMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId, fieldId};
  @override
  FavoriteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FavoriteRow(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      fieldId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}field_id'],
      )!,
    );
  }

  @override
  $FavoriteFieldsTable createAlias(String alias) {
    return $FavoriteFieldsTable(attachedDatabase, alias);
  }
}

class FavoriteRow extends DataClass implements Insertable<FavoriteRow> {
  final int userId;
  final int fieldId;
  const FavoriteRow({required this.userId, required this.fieldId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<int>(userId);
    map['field_id'] = Variable<int>(fieldId);
    return map;
  }

  FavoriteFieldsCompanion toCompanion(bool nullToAbsent) {
    return FavoriteFieldsCompanion(
      userId: Value(userId),
      fieldId: Value(fieldId),
    );
  }

  factory FavoriteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FavoriteRow(
      userId: serializer.fromJson<int>(json['userId']),
      fieldId: serializer.fromJson<int>(json['fieldId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<int>(userId),
      'fieldId': serializer.toJson<int>(fieldId),
    };
  }

  FavoriteRow copyWith({int? userId, int? fieldId}) => FavoriteRow(
    userId: userId ?? this.userId,
    fieldId: fieldId ?? this.fieldId,
  );
  FavoriteRow copyWithCompanion(FavoriteFieldsCompanion data) {
    return FavoriteRow(
      userId: data.userId.present ? data.userId.value : this.userId,
      fieldId: data.fieldId.present ? data.fieldId.value : this.fieldId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FavoriteRow(')
          ..write('userId: $userId, ')
          ..write('fieldId: $fieldId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(userId, fieldId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FavoriteRow &&
          other.userId == this.userId &&
          other.fieldId == this.fieldId);
}

class FavoriteFieldsCompanion extends UpdateCompanion<FavoriteRow> {
  final Value<int> userId;
  final Value<int> fieldId;
  final Value<int> rowid;
  const FavoriteFieldsCompanion({
    this.userId = const Value.absent(),
    this.fieldId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FavoriteFieldsCompanion.insert({
    required int userId,
    required int fieldId,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       fieldId = Value(fieldId);
  static Insertable<FavoriteRow> custom({
    Expression<int>? userId,
    Expression<int>? fieldId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (fieldId != null) 'field_id': fieldId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FavoriteFieldsCompanion copyWith({
    Value<int>? userId,
    Value<int>? fieldId,
    Value<int>? rowid,
  }) {
    return FavoriteFieldsCompanion(
      userId: userId ?? this.userId,
      fieldId: fieldId ?? this.fieldId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (fieldId.present) {
      map['field_id'] = Variable<int>(fieldId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FavoriteFieldsCompanion(')
          ..write('userId: $userId, ')
          ..write('fieldId: $fieldId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QueuedOperationsTable extends QueuedOperations
    with TableInfo<$QueuedOperationsTable, QueuedOperationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QueuedOperationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<int> userId = GeneratedColumn<int>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _rejectedAtMeta = const VerificationMeta(
    'rejectedAt',
  );
  @override
  late final GeneratedColumn<DateTime> rejectedAt = GeneratedColumn<DateTime>(
    'rejected_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rejectionMeta = const VerificationMeta(
    'rejection',
  );
  @override
  late final GeneratedColumn<String> rejection = GeneratedColumn<String>(
    'rejection',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    seq,
    key,
    userId,
    kind,
    payload,
    createdAt,
    attempts,
    rejectedAt,
    rejection,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'queued_operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<QueuedOperationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('rejected_at')) {
      context.handle(
        _rejectedAtMeta,
        rejectedAt.isAcceptableOrUnknown(data['rejected_at']!, _rejectedAtMeta),
      );
    }
    if (data.containsKey('rejection')) {
      context.handle(
        _rejectionMeta,
        rejection.isAcceptableOrUnknown(data['rejection']!, _rejectionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  QueuedOperationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QueuedOperationRow(
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      rejectedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}rejected_at'],
      ),
      rejection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rejection'],
      ),
    );
  }

  @override
  $QueuedOperationsTable createAlias(String alias) {
    return $QueuedOperationsTable(attachedDatabase, alias);
  }
}

class QueuedOperationRow extends DataClass
    implements Insertable<QueuedOperationRow> {
  /// Redosled nastanka: operacije se šalju redom, jedna po jedna.
  final int seq;

  /// Ključ (UUID v4) nastaje jednom, pri upisu u red, i ide u `Idempotency-Key` uz svaki pokušaj.
  final String key;
  final int userId;

  /// Vrsta operacije (`add_favorite`, `remove_favorite`, `rate_field`, `cancel_reservation`).
  final String kind;

  /// Podaci operacije kao JSON tekst.
  final String payload;

  /// Vreme na uređaju; služi samo za prikaz („otkazano u 14:05, čeka slanje“), ne za odluke servera.
  final DateTime createdAt;
  final int attempts;

  /// Popunjeno kada je server odbio operaciju; takva se više ne šalje.
  final DateTime? rejectedAt;

  /// `ErrorDto` kao JSON tekst: kod i podaci pravila (npr. ko je i kada promenio rezervaciju).
  final String? rejection;
  const QueuedOperationRow({
    required this.seq,
    required this.key,
    required this.userId,
    required this.kind,
    required this.payload,
    required this.createdAt,
    required this.attempts,
    this.rejectedAt,
    this.rejection,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    map['key'] = Variable<String>(key);
    map['user_id'] = Variable<int>(userId);
    map['kind'] = Variable<String>(kind);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || rejectedAt != null) {
      map['rejected_at'] = Variable<DateTime>(rejectedAt);
    }
    if (!nullToAbsent || rejection != null) {
      map['rejection'] = Variable<String>(rejection);
    }
    return map;
  }

  QueuedOperationsCompanion toCompanion(bool nullToAbsent) {
    return QueuedOperationsCompanion(
      seq: Value(seq),
      key: Value(key),
      userId: Value(userId),
      kind: Value(kind),
      payload: Value(payload),
      createdAt: Value(createdAt),
      attempts: Value(attempts),
      rejectedAt: rejectedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(rejectedAt),
      rejection: rejection == null && nullToAbsent
          ? const Value.absent()
          : Value(rejection),
    );
  }

  factory QueuedOperationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QueuedOperationRow(
      seq: serializer.fromJson<int>(json['seq']),
      key: serializer.fromJson<String>(json['key']),
      userId: serializer.fromJson<int>(json['userId']),
      kind: serializer.fromJson<String>(json['kind']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      attempts: serializer.fromJson<int>(json['attempts']),
      rejectedAt: serializer.fromJson<DateTime?>(json['rejectedAt']),
      rejection: serializer.fromJson<String?>(json['rejection']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'key': serializer.toJson<String>(key),
      'userId': serializer.toJson<int>(userId),
      'kind': serializer.toJson<String>(kind),
      'payload': serializer.toJson<String>(payload),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'attempts': serializer.toJson<int>(attempts),
      'rejectedAt': serializer.toJson<DateTime?>(rejectedAt),
      'rejection': serializer.toJson<String?>(rejection),
    };
  }

  QueuedOperationRow copyWith({
    int? seq,
    String? key,
    int? userId,
    String? kind,
    String? payload,
    DateTime? createdAt,
    int? attempts,
    Value<DateTime?> rejectedAt = const Value.absent(),
    Value<String?> rejection = const Value.absent(),
  }) => QueuedOperationRow(
    seq: seq ?? this.seq,
    key: key ?? this.key,
    userId: userId ?? this.userId,
    kind: kind ?? this.kind,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    attempts: attempts ?? this.attempts,
    rejectedAt: rejectedAt.present ? rejectedAt.value : this.rejectedAt,
    rejection: rejection.present ? rejection.value : this.rejection,
  );
  QueuedOperationRow copyWithCompanion(QueuedOperationsCompanion data) {
    return QueuedOperationRow(
      seq: data.seq.present ? data.seq.value : this.seq,
      key: data.key.present ? data.key.value : this.key,
      userId: data.userId.present ? data.userId.value : this.userId,
      kind: data.kind.present ? data.kind.value : this.kind,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      rejectedAt: data.rejectedAt.present
          ? data.rejectedAt.value
          : this.rejectedAt,
      rejection: data.rejection.present ? data.rejection.value : this.rejection,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QueuedOperationRow(')
          ..write('seq: $seq, ')
          ..write('key: $key, ')
          ..write('userId: $userId, ')
          ..write('kind: $kind, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('attempts: $attempts, ')
          ..write('rejectedAt: $rejectedAt, ')
          ..write('rejection: $rejection')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    seq,
    key,
    userId,
    kind,
    payload,
    createdAt,
    attempts,
    rejectedAt,
    rejection,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QueuedOperationRow &&
          other.seq == this.seq &&
          other.key == this.key &&
          other.userId == this.userId &&
          other.kind == this.kind &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.attempts == this.attempts &&
          other.rejectedAt == this.rejectedAt &&
          other.rejection == this.rejection);
}

class QueuedOperationsCompanion extends UpdateCompanion<QueuedOperationRow> {
  final Value<int> seq;
  final Value<String> key;
  final Value<int> userId;
  final Value<String> kind;
  final Value<String> payload;
  final Value<DateTime> createdAt;
  final Value<int> attempts;
  final Value<DateTime?> rejectedAt;
  final Value<String?> rejection;
  const QueuedOperationsCompanion({
    this.seq = const Value.absent(),
    this.key = const Value.absent(),
    this.userId = const Value.absent(),
    this.kind = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attempts = const Value.absent(),
    this.rejectedAt = const Value.absent(),
    this.rejection = const Value.absent(),
  });
  QueuedOperationsCompanion.insert({
    this.seq = const Value.absent(),
    required String key,
    required int userId,
    required String kind,
    required String payload,
    required DateTime createdAt,
    this.attempts = const Value.absent(),
    this.rejectedAt = const Value.absent(),
    this.rejection = const Value.absent(),
  }) : key = Value(key),
       userId = Value(userId),
       kind = Value(kind),
       payload = Value(payload),
       createdAt = Value(createdAt);
  static Insertable<QueuedOperationRow> custom({
    Expression<int>? seq,
    Expression<String>? key,
    Expression<int>? userId,
    Expression<String>? kind,
    Expression<String>? payload,
    Expression<DateTime>? createdAt,
    Expression<int>? attempts,
    Expression<DateTime>? rejectedAt,
    Expression<String>? rejection,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (key != null) 'key': key,
      if (userId != null) 'user_id': userId,
      if (kind != null) 'kind': kind,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (attempts != null) 'attempts': attempts,
      if (rejectedAt != null) 'rejected_at': rejectedAt,
      if (rejection != null) 'rejection': rejection,
    });
  }

  QueuedOperationsCompanion copyWith({
    Value<int>? seq,
    Value<String>? key,
    Value<int>? userId,
    Value<String>? kind,
    Value<String>? payload,
    Value<DateTime>? createdAt,
    Value<int>? attempts,
    Value<DateTime?>? rejectedAt,
    Value<String?>? rejection,
  }) {
    return QueuedOperationsCompanion(
      seq: seq ?? this.seq,
      key: key ?? this.key,
      userId: userId ?? this.userId,
      kind: kind ?? this.kind,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      attempts: attempts ?? this.attempts,
      rejectedAt: rejectedAt ?? this.rejectedAt,
      rejection: rejection ?? this.rejection,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<int>(userId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (rejectedAt.present) {
      map['rejected_at'] = Variable<DateTime>(rejectedAt.value);
    }
    if (rejection.present) {
      map['rejection'] = Variable<String>(rejection.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QueuedOperationsCompanion(')
          ..write('seq: $seq, ')
          ..write('key: $key, ')
          ..write('userId: $userId, ')
          ..write('kind: $kind, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('attempts: $attempts, ')
          ..write('rejectedAt: $rejectedAt, ')
          ..write('rejection: $rejection')
          ..write(')'))
        .toString();
  }
}

class $SyncStatesTable extends SyncStates
    with TableInfo<$SyncStatesTable, SyncStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _refreshedAtMeta = const VerificationMeta(
    'refreshedAt',
  );
  @override
  late final GeneratedColumn<DateTime> refreshedAt = GeneratedColumn<DateTime>(
    'refreshed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _failureMeta = const VerificationMeta(
    'failure',
  );
  @override
  late final GeneratedColumn<String> failure = GeneratedColumn<String>(
    'failure',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [scope, refreshedAt, failure];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('refreshed_at')) {
      context.handle(
        _refreshedAtMeta,
        refreshedAt.isAcceptableOrUnknown(
          data['refreshed_at']!,
          _refreshedAtMeta,
        ),
      );
    }
    if (data.containsKey('failure')) {
      context.handle(
        _failureMeta,
        failure.isAcceptableOrUnknown(data['failure']!, _failureMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scope};
  @override
  SyncStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateRow(
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      refreshedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}refreshed_at'],
      ),
      failure: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}failure'],
      ),
    );
  }

  @override
  $SyncStatesTable createAlias(String alias) {
    return $SyncStatesTable(attachedDatabase, alias);
  }
}

class SyncStateRow extends DataClass implements Insertable<SyncStateRow> {
  /// `fields`, `reservations:<korisnik>`, `favorites:<korisnik>`.
  final String scope;
  final DateTime? refreshedAt;
  final String? failure;
  const SyncStateRow({required this.scope, this.refreshedAt, this.failure});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scope'] = Variable<String>(scope);
    if (!nullToAbsent || refreshedAt != null) {
      map['refreshed_at'] = Variable<DateTime>(refreshedAt);
    }
    if (!nullToAbsent || failure != null) {
      map['failure'] = Variable<String>(failure);
    }
    return map;
  }

  SyncStatesCompanion toCompanion(bool nullToAbsent) {
    return SyncStatesCompanion(
      scope: Value(scope),
      refreshedAt: refreshedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(refreshedAt),
      failure: failure == null && nullToAbsent
          ? const Value.absent()
          : Value(failure),
    );
  }

  factory SyncStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateRow(
      scope: serializer.fromJson<String>(json['scope']),
      refreshedAt: serializer.fromJson<DateTime?>(json['refreshedAt']),
      failure: serializer.fromJson<String?>(json['failure']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scope': serializer.toJson<String>(scope),
      'refreshedAt': serializer.toJson<DateTime?>(refreshedAt),
      'failure': serializer.toJson<String?>(failure),
    };
  }

  SyncStateRow copyWith({
    String? scope,
    Value<DateTime?> refreshedAt = const Value.absent(),
    Value<String?> failure = const Value.absent(),
  }) => SyncStateRow(
    scope: scope ?? this.scope,
    refreshedAt: refreshedAt.present ? refreshedAt.value : this.refreshedAt,
    failure: failure.present ? failure.value : this.failure,
  );
  SyncStateRow copyWithCompanion(SyncStatesCompanion data) {
    return SyncStateRow(
      scope: data.scope.present ? data.scope.value : this.scope,
      refreshedAt: data.refreshedAt.present
          ? data.refreshedAt.value
          : this.refreshedAt,
      failure: data.failure.present ? data.failure.value : this.failure,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateRow(')
          ..write('scope: $scope, ')
          ..write('refreshedAt: $refreshedAt, ')
          ..write('failure: $failure')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(scope, refreshedAt, failure);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateRow &&
          other.scope == this.scope &&
          other.refreshedAt == this.refreshedAt &&
          other.failure == this.failure);
}

class SyncStatesCompanion extends UpdateCompanion<SyncStateRow> {
  final Value<String> scope;
  final Value<DateTime?> refreshedAt;
  final Value<String?> failure;
  final Value<int> rowid;
  const SyncStatesCompanion({
    this.scope = const Value.absent(),
    this.refreshedAt = const Value.absent(),
    this.failure = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStatesCompanion.insert({
    required String scope,
    this.refreshedAt = const Value.absent(),
    this.failure = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : scope = Value(scope);
  static Insertable<SyncStateRow> custom({
    Expression<String>? scope,
    Expression<DateTime>? refreshedAt,
    Expression<String>? failure,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scope != null) 'scope': scope,
      if (refreshedAt != null) 'refreshed_at': refreshedAt,
      if (failure != null) 'failure': failure,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStatesCompanion copyWith({
    Value<String>? scope,
    Value<DateTime?>? refreshedAt,
    Value<String?>? failure,
    Value<int>? rowid,
  }) {
    return SyncStatesCompanion(
      scope: scope ?? this.scope,
      refreshedAt: refreshedAt ?? this.refreshedAt,
      failure: failure ?? this.failure,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (refreshedAt.present) {
      map['refreshed_at'] = Variable<DateTime>(refreshedAt.value);
    }
    if (failure.present) {
      map['failure'] = Variable<String>(failure.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStatesCompanion(')
          ..write('scope: $scope, ')
          ..write('refreshedAt: $refreshedAt, ')
          ..write('failure: $failure, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedSessionsTable extends SavedSessions
    with TableInfo<$SavedSessionsTable, SavedSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, json];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('json')) {
      context.handle(
        _jsonMeta,
        json.isAcceptableOrUnknown(data['json']!, _jsonMeta),
      );
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedSessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      json: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}json'],
      )!,
    );
  }

  @override
  $SavedSessionsTable createAlias(String alias) {
    return $SavedSessionsTable(attachedDatabase, alias);
  }
}

class SavedSessionRow extends DataClass implements Insertable<SavedSessionRow> {
  final int id;

  /// `SessionDto` bez tokena, kao JSON tekst.
  final String json;
  const SavedSessionRow({required this.id, required this.json});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['json'] = Variable<String>(json);
    return map;
  }

  SavedSessionsCompanion toCompanion(bool nullToAbsent) {
    return SavedSessionsCompanion(id: Value(id), json: Value(json));
  }

  factory SavedSessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedSessionRow(
      id: serializer.fromJson<int>(json['id']),
      json: serializer.fromJson<String>(json['json']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'json': serializer.toJson<String>(json),
    };
  }

  SavedSessionRow copyWith({int? id, String? json}) =>
      SavedSessionRow(id: id ?? this.id, json: json ?? this.json);
  SavedSessionRow copyWithCompanion(SavedSessionsCompanion data) {
    return SavedSessionRow(
      id: data.id.present ? data.id.value : this.id,
      json: data.json.present ? data.json.value : this.json,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedSessionRow(')
          ..write('id: $id, ')
          ..write('json: $json')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, json);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedSessionRow &&
          other.id == this.id &&
          other.json == this.json);
}

class SavedSessionsCompanion extends UpdateCompanion<SavedSessionRow> {
  final Value<int> id;
  final Value<String> json;
  const SavedSessionsCompanion({
    this.id = const Value.absent(),
    this.json = const Value.absent(),
  });
  SavedSessionsCompanion.insert({
    this.id = const Value.absent(),
    required String json,
  }) : json = Value(json);
  static Insertable<SavedSessionRow> custom({
    Expression<int>? id,
    Expression<String>? json,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (json != null) 'json': json,
    });
  }

  SavedSessionsCompanion copyWith({Value<int>? id, Value<String>? json}) {
    return SavedSessionsCompanion(id: id ?? this.id, json: json ?? this.json);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedSessionsCompanion(')
          ..write('id: $id, ')
          ..write('json: $json')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CachedFieldsTable cachedFields = $CachedFieldsTable(this);
  late final $CachedReservationsTable cachedReservations =
      $CachedReservationsTable(this);
  late final $FavoriteFieldsTable favoriteFields = $FavoriteFieldsTable(this);
  late final $QueuedOperationsTable queuedOperations = $QueuedOperationsTable(
    this,
  );
  late final $SyncStatesTable syncStates = $SyncStatesTable(this);
  late final $SavedSessionsTable savedSessions = $SavedSessionsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedFields,
    cachedReservations,
    favoriteFields,
    queuedOperations,
    syncStates,
    savedSessions,
  ];
}

typedef $$CachedFieldsTableCreateCompanionBuilder =
    CachedFieldsCompanion Function({
      Value<int> id,
      required String name,
      required String city,
      required String sport,
      required bool listed,
      required String json,
    });
typedef $$CachedFieldsTableUpdateCompanionBuilder =
    CachedFieldsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> city,
      Value<String> sport,
      Value<bool> listed,
      Value<String> json,
    });

class $$CachedFieldsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedFieldsTable> {
  $$CachedFieldsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sport => $composableBuilder(
    column: $table.sport,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get listed => $composableBuilder(
    column: $table.listed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedFieldsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedFieldsTable> {
  $$CachedFieldsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get city => $composableBuilder(
    column: $table.city,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sport => $composableBuilder(
    column: $table.sport,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get listed => $composableBuilder(
    column: $table.listed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedFieldsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedFieldsTable> {
  $$CachedFieldsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get city =>
      $composableBuilder(column: $table.city, builder: (column) => column);

  GeneratedColumn<String> get sport =>
      $composableBuilder(column: $table.sport, builder: (column) => column);

  GeneratedColumn<bool> get listed =>
      $composableBuilder(column: $table.listed, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);
}

class $$CachedFieldsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedFieldsTable,
          CachedFieldRow,
          $$CachedFieldsTableFilterComposer,
          $$CachedFieldsTableOrderingComposer,
          $$CachedFieldsTableAnnotationComposer,
          $$CachedFieldsTableCreateCompanionBuilder,
          $$CachedFieldsTableUpdateCompanionBuilder,
          (
            CachedFieldRow,
            BaseReferences<_$AppDatabase, $CachedFieldsTable, CachedFieldRow>,
          ),
          CachedFieldRow,
          PrefetchHooks Function()
        > {
  $$CachedFieldsTableTableManager(_$AppDatabase db, $CachedFieldsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedFieldsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedFieldsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedFieldsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> city = const Value.absent(),
                Value<String> sport = const Value.absent(),
                Value<bool> listed = const Value.absent(),
                Value<String> json = const Value.absent(),
              }) => CachedFieldsCompanion(
                id: id,
                name: name,
                city: city,
                sport: sport,
                listed: listed,
                json: json,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String city,
                required String sport,
                required bool listed,
                required String json,
              }) => CachedFieldsCompanion.insert(
                id: id,
                name: name,
                city: city,
                sport: sport,
                listed: listed,
                json: json,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedFieldsTable, CachedFieldRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedFieldsTable,
                    CachedFieldRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedFieldsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedFieldsTable,
      CachedFieldRow,
      $$CachedFieldsTableFilterComposer,
      $$CachedFieldsTableOrderingComposer,
      $$CachedFieldsTableAnnotationComposer,
      $$CachedFieldsTableCreateCompanionBuilder,
      $$CachedFieldsTableUpdateCompanionBuilder,
      (
        CachedFieldRow,
        BaseReferences<_$AppDatabase, $CachedFieldsTable, CachedFieldRow>,
      ),
      CachedFieldRow,
      PrefetchHooks Function()
    >;
typedef $$CachedReservationsTableCreateCompanionBuilder =
    CachedReservationsCompanion Function({
      Value<int> id,
      required int userId,
      required int fieldId,
      required String status,
      required DateTime startTime,
      required String json,
    });
typedef $$CachedReservationsTableUpdateCompanionBuilder =
    CachedReservationsCompanion Function({
      Value<int> id,
      Value<int> userId,
      Value<int> fieldId,
      Value<String> status,
      Value<DateTime> startTime,
      Value<String> json,
    });

class $$CachedReservationsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedReservationsTable> {
  $$CachedReservationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fieldId => $composableBuilder(
    column: $table.fieldId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedReservationsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedReservationsTable> {
  $$CachedReservationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fieldId => $composableBuilder(
    column: $table.fieldId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedReservationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedReservationsTable> {
  $$CachedReservationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<int> get fieldId =>
      $composableBuilder(column: $table.fieldId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get startTime =>
      $composableBuilder(column: $table.startTime, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);
}

class $$CachedReservationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedReservationsTable,
          CachedReservationRow,
          $$CachedReservationsTableFilterComposer,
          $$CachedReservationsTableOrderingComposer,
          $$CachedReservationsTableAnnotationComposer,
          $$CachedReservationsTableCreateCompanionBuilder,
          $$CachedReservationsTableUpdateCompanionBuilder,
          (
            CachedReservationRow,
            BaseReferences<
              _$AppDatabase,
              $CachedReservationsTable,
              CachedReservationRow
            >,
          ),
          CachedReservationRow,
          PrefetchHooks Function()
        > {
  $$CachedReservationsTableTableManager(
    _$AppDatabase db,
    $CachedReservationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedReservationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedReservationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedReservationsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> userId = const Value.absent(),
                Value<int> fieldId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<DateTime> startTime = const Value.absent(),
                Value<String> json = const Value.absent(),
              }) => CachedReservationsCompanion(
                id: id,
                userId: userId,
                fieldId: fieldId,
                status: status,
                startTime: startTime,
                json: json,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int userId,
                required int fieldId,
                required String status,
                required DateTime startTime,
                required String json,
              }) => CachedReservationsCompanion.insert(
                id: id,
                userId: userId,
                fieldId: fieldId,
                status: status,
                startTime: startTime,
                json: json,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedReservationsTable, CachedReservationRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedReservationsTable,
                    CachedReservationRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedReservationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedReservationsTable,
      CachedReservationRow,
      $$CachedReservationsTableFilterComposer,
      $$CachedReservationsTableOrderingComposer,
      $$CachedReservationsTableAnnotationComposer,
      $$CachedReservationsTableCreateCompanionBuilder,
      $$CachedReservationsTableUpdateCompanionBuilder,
      (
        CachedReservationRow,
        BaseReferences<
          _$AppDatabase,
          $CachedReservationsTable,
          CachedReservationRow
        >,
      ),
      CachedReservationRow,
      PrefetchHooks Function()
    >;
typedef $$FavoriteFieldsTableCreateCompanionBuilder =
    FavoriteFieldsCompanion Function({
      required int userId,
      required int fieldId,
      Value<int> rowid,
    });
typedef $$FavoriteFieldsTableUpdateCompanionBuilder =
    FavoriteFieldsCompanion Function({
      Value<int> userId,
      Value<int> fieldId,
      Value<int> rowid,
    });

class $$FavoriteFieldsTableFilterComposer
    extends Composer<_$AppDatabase, $FavoriteFieldsTable> {
  $$FavoriteFieldsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fieldId => $composableBuilder(
    column: $table.fieldId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FavoriteFieldsTableOrderingComposer
    extends Composer<_$AppDatabase, $FavoriteFieldsTable> {
  $$FavoriteFieldsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fieldId => $composableBuilder(
    column: $table.fieldId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FavoriteFieldsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FavoriteFieldsTable> {
  $$FavoriteFieldsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<int> get fieldId =>
      $composableBuilder(column: $table.fieldId, builder: (column) => column);
}

class $$FavoriteFieldsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FavoriteFieldsTable,
          FavoriteRow,
          $$FavoriteFieldsTableFilterComposer,
          $$FavoriteFieldsTableOrderingComposer,
          $$FavoriteFieldsTableAnnotationComposer,
          $$FavoriteFieldsTableCreateCompanionBuilder,
          $$FavoriteFieldsTableUpdateCompanionBuilder,
          (
            FavoriteRow,
            BaseReferences<_$AppDatabase, $FavoriteFieldsTable, FavoriteRow>,
          ),
          FavoriteRow,
          PrefetchHooks Function()
        > {
  $$FavoriteFieldsTableTableManager(
    _$AppDatabase db,
    $FavoriteFieldsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FavoriteFieldsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FavoriteFieldsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FavoriteFieldsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> userId = const Value.absent(),
                Value<int> fieldId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FavoriteFieldsCompanion(
                userId: userId,
                fieldId: fieldId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int userId,
                required int fieldId,
                Value<int> rowid = const Value.absent(),
              }) => FavoriteFieldsCompanion.insert(
                userId: userId,
                fieldId: fieldId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FavoriteFieldsTable, FavoriteRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $FavoriteFieldsTable,
                    FavoriteRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FavoriteFieldsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FavoriteFieldsTable,
      FavoriteRow,
      $$FavoriteFieldsTableFilterComposer,
      $$FavoriteFieldsTableOrderingComposer,
      $$FavoriteFieldsTableAnnotationComposer,
      $$FavoriteFieldsTableCreateCompanionBuilder,
      $$FavoriteFieldsTableUpdateCompanionBuilder,
      (
        FavoriteRow,
        BaseReferences<_$AppDatabase, $FavoriteFieldsTable, FavoriteRow>,
      ),
      FavoriteRow,
      PrefetchHooks Function()
    >;
typedef $$QueuedOperationsTableCreateCompanionBuilder =
    QueuedOperationsCompanion Function({
      Value<int> seq,
      required String key,
      required int userId,
      required String kind,
      required String payload,
      required DateTime createdAt,
      Value<int> attempts,
      Value<DateTime?> rejectedAt,
      Value<String?> rejection,
    });
typedef $$QueuedOperationsTableUpdateCompanionBuilder =
    QueuedOperationsCompanion Function({
      Value<int> seq,
      Value<String> key,
      Value<int> userId,
      Value<String> kind,
      Value<String> payload,
      Value<DateTime> createdAt,
      Value<int> attempts,
      Value<DateTime?> rejectedAt,
      Value<String?> rejection,
    });

class $$QueuedOperationsTableFilterComposer
    extends Composer<_$AppDatabase, $QueuedOperationsTable> {
  $$QueuedOperationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get rejectedAt => $composableBuilder(
    column: $table.rejectedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rejection => $composableBuilder(
    column: $table.rejection,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QueuedOperationsTableOrderingComposer
    extends Composer<_$AppDatabase, $QueuedOperationsTable> {
  $$QueuedOperationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get rejectedAt => $composableBuilder(
    column: $table.rejectedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rejection => $composableBuilder(
    column: $table.rejection,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QueuedOperationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $QueuedOperationsTable> {
  $$QueuedOperationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<int> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<DateTime> get rejectedAt => $composableBuilder(
    column: $table.rejectedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rejection =>
      $composableBuilder(column: $table.rejection, builder: (column) => column);
}

class $$QueuedOperationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $QueuedOperationsTable,
          QueuedOperationRow,
          $$QueuedOperationsTableFilterComposer,
          $$QueuedOperationsTableOrderingComposer,
          $$QueuedOperationsTableAnnotationComposer,
          $$QueuedOperationsTableCreateCompanionBuilder,
          $$QueuedOperationsTableUpdateCompanionBuilder,
          (
            QueuedOperationRow,
            BaseReferences<
              _$AppDatabase,
              $QueuedOperationsTable,
              QueuedOperationRow
            >,
          ),
          QueuedOperationRow,
          PrefetchHooks Function()
        > {
  $$QueuedOperationsTableTableManager(
    _$AppDatabase db,
    $QueuedOperationsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QueuedOperationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QueuedOperationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QueuedOperationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<int> userId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime?> rejectedAt = const Value.absent(),
                Value<String?> rejection = const Value.absent(),
              }) => QueuedOperationsCompanion(
                seq: seq,
                key: key,
                userId: userId,
                kind: kind,
                payload: payload,
                createdAt: createdAt,
                attempts: attempts,
                rejectedAt: rejectedAt,
                rejection: rejection,
              ),
          createCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                required String key,
                required int userId,
                required String kind,
                required String payload,
                required DateTime createdAt,
                Value<int> attempts = const Value.absent(),
                Value<DateTime?> rejectedAt = const Value.absent(),
                Value<String?> rejection = const Value.absent(),
              }) => QueuedOperationsCompanion.insert(
                seq: seq,
                key: key,
                userId: userId,
                kind: kind,
                payload: payload,
                createdAt: createdAt,
                attempts: attempts,
                rejectedAt: rejectedAt,
                rejection: rejection,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$QueuedOperationsTable, QueuedOperationRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $QueuedOperationsTable,
                    QueuedOperationRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QueuedOperationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $QueuedOperationsTable,
      QueuedOperationRow,
      $$QueuedOperationsTableFilterComposer,
      $$QueuedOperationsTableOrderingComposer,
      $$QueuedOperationsTableAnnotationComposer,
      $$QueuedOperationsTableCreateCompanionBuilder,
      $$QueuedOperationsTableUpdateCompanionBuilder,
      (
        QueuedOperationRow,
        BaseReferences<
          _$AppDatabase,
          $QueuedOperationsTable,
          QueuedOperationRow
        >,
      ),
      QueuedOperationRow,
      PrefetchHooks Function()
    >;
typedef $$SyncStatesTableCreateCompanionBuilder = SyncStatesCompanion Function({
  required String scope,
  Value<DateTime?> refreshedAt,
  Value<String?> failure,
  Value<int> rowid,
});
typedef $$SyncStatesTableUpdateCompanionBuilder = SyncStatesCompanion Function({
  Value<String> scope,
  Value<DateTime?> refreshedAt,
  Value<String?> failure,
  Value<int> rowid,
});

class $$SyncStatesTableFilterComposer
    extends Composer<_$AppDatabase, $SyncStatesTable> {
  $$SyncStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get refreshedAt => $composableBuilder(
    column: $table.refreshedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get failure => $composableBuilder(
    column: $table.failure,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStatesTable> {
  $$SyncStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get refreshedAt => $composableBuilder(
    column: $table.refreshedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get failure => $composableBuilder(
    column: $table.failure,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStatesTable> {
  $$SyncStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<DateTime> get refreshedAt => $composableBuilder(
    column: $table.refreshedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get failure =>
      $composableBuilder(column: $table.failure, builder: (column) => column);
}

class $$SyncStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStatesTable,
          SyncStateRow,
          $$SyncStatesTableFilterComposer,
          $$SyncStatesTableOrderingComposer,
          $$SyncStatesTableAnnotationComposer,
          $$SyncStatesTableCreateCompanionBuilder,
          $$SyncStatesTableUpdateCompanionBuilder,
          (
            SyncStateRow,
            BaseReferences<_$AppDatabase, $SyncStatesTable, SyncStateRow>,
          ),
          SyncStateRow,
          PrefetchHooks Function()
        > {
  $$SyncStatesTableTableManager(_$AppDatabase db, $SyncStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> scope = const Value.absent(),
                Value<DateTime?> refreshedAt = const Value.absent(),
                Value<String?> failure = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStatesCompanion(
                scope: scope,
                refreshedAt: refreshedAt,
                failure: failure,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scope,
                Value<DateTime?> refreshedAt = const Value.absent(),
                Value<String?> failure = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncStatesCompanion.insert(
                scope: scope,
                refreshedAt: refreshedAt,
                failure: failure,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncStatesTable, SyncStateRow>(table),
                  BaseReferences<_$AppDatabase, $SyncStatesTable, SyncStateRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStatesTable,
      SyncStateRow,
      $$SyncStatesTableFilterComposer,
      $$SyncStatesTableOrderingComposer,
      $$SyncStatesTableAnnotationComposer,
      $$SyncStatesTableCreateCompanionBuilder,
      $$SyncStatesTableUpdateCompanionBuilder,
      (
        SyncStateRow,
        BaseReferences<_$AppDatabase, $SyncStatesTable, SyncStateRow>,
      ),
      SyncStateRow,
      PrefetchHooks Function()
    >;
typedef $$SavedSessionsTableCreateCompanionBuilder =
    SavedSessionsCompanion Function({Value<int> id, required String json});
typedef $$SavedSessionsTableUpdateCompanionBuilder =
    SavedSessionsCompanion Function({Value<int> id, Value<String> json});

class $$SavedSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $SavedSessionsTable> {
  $$SavedSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SavedSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SavedSessionsTable> {
  $$SavedSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get json => $composableBuilder(
    column: $table.json,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SavedSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavedSessionsTable> {
  $$SavedSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => column);
}

class $$SavedSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SavedSessionsTable,
          SavedSessionRow,
          $$SavedSessionsTableFilterComposer,
          $$SavedSessionsTableOrderingComposer,
          $$SavedSessionsTableAnnotationComposer,
          $$SavedSessionsTableCreateCompanionBuilder,
          $$SavedSessionsTableUpdateCompanionBuilder,
          (
            SavedSessionRow,
            BaseReferences<_$AppDatabase, $SavedSessionsTable, SavedSessionRow>,
          ),
          SavedSessionRow,
          PrefetchHooks Function()
        > {
  $$SavedSessionsTableTableManager(_$AppDatabase db, $SavedSessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> json = const Value.absent(),
          }) => SavedSessionsCompanion(id: id, json: json),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String json,
          }) => SavedSessionsCompanion.insert(id: id, json: json),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedSessionsTable, SavedSessionRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SavedSessionsTable,
                    SavedSessionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SavedSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SavedSessionsTable,
      SavedSessionRow,
      $$SavedSessionsTableFilterComposer,
      $$SavedSessionsTableOrderingComposer,
      $$SavedSessionsTableAnnotationComposer,
      $$SavedSessionsTableCreateCompanionBuilder,
      $$SavedSessionsTableUpdateCompanionBuilder,
      (
        SavedSessionRow,
        BaseReferences<_$AppDatabase, $SavedSessionsTable, SavedSessionRow>,
      ),
      SavedSessionRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CachedFieldsTableTableManager get cachedFields =>
      $$CachedFieldsTableTableManager(_db, _db.cachedFields);
  $$CachedReservationsTableTableManager get cachedReservations =>
      $$CachedReservationsTableTableManager(_db, _db.cachedReservations);
  $$FavoriteFieldsTableTableManager get favoriteFields =>
      $$FavoriteFieldsTableTableManager(_db, _db.favoriteFields);
  $$QueuedOperationsTableTableManager get queuedOperations =>
      $$QueuedOperationsTableTableManager(_db, _db.queuedOperations);
  $$SyncStatesTableTableManager get syncStates =>
      $$SyncStatesTableTableManager(_db, _db.syncStates);
  $$SavedSessionsTableTableManager get savedSessions =>
      $$SavedSessionsTableTableManager(_db, _db.savedSessions);
}

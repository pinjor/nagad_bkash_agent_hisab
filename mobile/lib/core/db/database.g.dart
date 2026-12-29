// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $TransactionsTable extends Transactions
    with TableInfo<$TransactionsTable, TxnRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _txnTypeMeta = const VerificationMeta(
    'txnType',
  );
  @override
  late final GeneratedColumn<String> txnType = GeneratedColumn<String>(
    'txn_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaisaMeta = const VerificationMeta(
    'amountPaisa',
  );
  @override
  late final GeneratedColumn<int> amountPaisa = GeneratedColumn<int>(
    'amount_paisa',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('active'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedMeta = const VerificationMeta('synced');
  @override
  late final GeneratedColumn<bool> synced = GeneratedColumn<bool>(
    'synced',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("synced" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _deletedMeta = const VerificationMeta(
    'deleted',
  );
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _voidReasonMeta = const VerificationMeta(
    'voidReason',
  );
  @override
  late final GeneratedColumn<String> voidReason = GeneratedColumn<String>(
    'void_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _partyMeta = const VerificationMeta('party');
  @override
  late final GeneratedColumn<String> party = GeneratedColumn<String>(
    'party',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _writerMeta = const VerificationMeta('writer');
  @override
  late final GeneratedColumn<String> writer = GeneratedColumn<String>(
    'writer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _loanIdMeta = const VerificationMeta('loanId');
  @override
  late final GeneratedColumn<String> loanId = GeneratedColumn<String>(
    'loan_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loanEventIdMeta = const VerificationMeta(
    'loanEventId',
  );
  @override
  late final GeneratedColumn<String> loanEventId = GeneratedColumn<String>(
    'loan_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    txnType,
    amountPaisa,
    date,
    status,
    createdAt,
    updatedAt,
    deviceId,
    synced,
    version,
    deleted,
    voidReason,
    phone,
    party,
    writer,
    loanId,
    loanEventId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transactions';
  @override
  VerificationContext validateIntegrity(
    Insertable<TxnRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('txn_type')) {
      context.handle(
        _txnTypeMeta,
        txnType.isAcceptableOrUnknown(data['txn_type']!, _txnTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_txnTypeMeta);
    }
    if (data.containsKey('amount_paisa')) {
      context.handle(
        _amountPaisaMeta,
        amountPaisa.isAcceptableOrUnknown(
          data['amount_paisa']!,
          _amountPaisaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaisaMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('synced')) {
      context.handle(
        _syncedMeta,
        synced.isAcceptableOrUnknown(data['synced']!, _syncedMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('deleted')) {
      context.handle(
        _deletedMeta,
        deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta),
      );
    }
    if (data.containsKey('void_reason')) {
      context.handle(
        _voidReasonMeta,
        voidReason.isAcceptableOrUnknown(data['void_reason']!, _voidReasonMeta),
      );
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('party')) {
      context.handle(
        _partyMeta,
        party.isAcceptableOrUnknown(data['party']!, _partyMeta),
      );
    }
    if (data.containsKey('writer')) {
      context.handle(
        _writerMeta,
        writer.isAcceptableOrUnknown(data['writer']!, _writerMeta),
      );
    }
    if (data.containsKey('loan_id')) {
      context.handle(
        _loanIdMeta,
        loanId.isAcceptableOrUnknown(data['loan_id']!, _loanIdMeta),
      );
    }
    if (data.containsKey('loan_event_id')) {
      context.handle(
        _loanEventIdMeta,
        loanEventId.isAcceptableOrUnknown(
          data['loan_event_id']!,
          _loanEventIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TxnRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TxnRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      txnType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}txn_type'],
      )!,
      amountPaisa: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paisa'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      synced: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}synced'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
      voidReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}void_reason'],
      ),
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      )!,
      party: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}party'],
      )!,
      writer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}writer'],
      )!,
      loanId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}loan_id'],
      ),
      loanEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}loan_event_id'],
      ),
    );
  }

  @override
  $TransactionsTable createAlias(String alias) {
    return $TransactionsTable(attachedDatabase, alias);
  }
}

class TxnRow extends DataClass implements Insertable<TxnRow> {
  final String id;
  final String txnType;
  final int amountPaisa;
  final String date;
  final String status;
  final int createdAt;
  final int updatedAt;
  final String deviceId;
  final bool synced;
  final int version;
  final bool deleted;
  final String? voidReason;
  final String phone;
  final String party;
  final String writer;
  final String? loanId;
  final String? loanEventId;
  const TxnRow({
    required this.id,
    required this.txnType,
    required this.amountPaisa,
    required this.date,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.deviceId,
    required this.synced,
    required this.version,
    required this.deleted,
    this.voidReason,
    required this.phone,
    required this.party,
    required this.writer,
    this.loanId,
    this.loanEventId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['txn_type'] = Variable<String>(txnType);
    map['amount_paisa'] = Variable<int>(amountPaisa);
    map['date'] = Variable<String>(date);
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    map['device_id'] = Variable<String>(deviceId);
    map['synced'] = Variable<bool>(synced);
    map['version'] = Variable<int>(version);
    map['deleted'] = Variable<bool>(deleted);
    if (!nullToAbsent || voidReason != null) {
      map['void_reason'] = Variable<String>(voidReason);
    }
    map['phone'] = Variable<String>(phone);
    map['party'] = Variable<String>(party);
    map['writer'] = Variable<String>(writer);
    if (!nullToAbsent || loanId != null) {
      map['loan_id'] = Variable<String>(loanId);
    }
    if (!nullToAbsent || loanEventId != null) {
      map['loan_event_id'] = Variable<String>(loanEventId);
    }
    return map;
  }

  TransactionsCompanion toCompanion(bool nullToAbsent) {
    return TransactionsCompanion(
      id: Value(id),
      txnType: Value(txnType),
      amountPaisa: Value(amountPaisa),
      date: Value(date),
      status: Value(status),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deviceId: Value(deviceId),
      synced: Value(synced),
      version: Value(version),
      deleted: Value(deleted),
      voidReason: voidReason == null && nullToAbsent
          ? const Value.absent()
          : Value(voidReason),
      phone: Value(phone),
      party: Value(party),
      writer: Value(writer),
      loanId: loanId == null && nullToAbsent
          ? const Value.absent()
          : Value(loanId),
      loanEventId: loanEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(loanEventId),
    );
  }

  factory TxnRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TxnRow(
      id: serializer.fromJson<String>(json['id']),
      txnType: serializer.fromJson<String>(json['txnType']),
      amountPaisa: serializer.fromJson<int>(json['amountPaisa']),
      date: serializer.fromJson<String>(json['date']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      synced: serializer.fromJson<bool>(json['synced']),
      version: serializer.fromJson<int>(json['version']),
      deleted: serializer.fromJson<bool>(json['deleted']),
      voidReason: serializer.fromJson<String?>(json['voidReason']),
      phone: serializer.fromJson<String>(json['phone']),
      party: serializer.fromJson<String>(json['party']),
      writer: serializer.fromJson<String>(json['writer']),
      loanId: serializer.fromJson<String?>(json['loanId']),
      loanEventId: serializer.fromJson<String?>(json['loanEventId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'txnType': serializer.toJson<String>(txnType),
      'amountPaisa': serializer.toJson<int>(amountPaisa),
      'date': serializer.toJson<String>(date),
      'status': serializer.toJson<String>(status),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deviceId': serializer.toJson<String>(deviceId),
      'synced': serializer.toJson<bool>(synced),
      'version': serializer.toJson<int>(version),
      'deleted': serializer.toJson<bool>(deleted),
      'voidReason': serializer.toJson<String?>(voidReason),
      'phone': serializer.toJson<String>(phone),
      'party': serializer.toJson<String>(party),
      'writer': serializer.toJson<String>(writer),
      'loanId': serializer.toJson<String?>(loanId),
      'loanEventId': serializer.toJson<String?>(loanEventId),
    };
  }

  TxnRow copyWith({
    String? id,
    String? txnType,
    int? amountPaisa,
    String? date,
    String? status,
    int? createdAt,
    int? updatedAt,
    String? deviceId,
    bool? synced,
    int? version,
    bool? deleted,
    Value<String?> voidReason = const Value.absent(),
    String? phone,
    String? party,
    String? writer,
    Value<String?> loanId = const Value.absent(),
    Value<String?> loanEventId = const Value.absent(),
  }) => TxnRow(
    id: id ?? this.id,
    txnType: txnType ?? this.txnType,
    amountPaisa: amountPaisa ?? this.amountPaisa,
    date: date ?? this.date,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deviceId: deviceId ?? this.deviceId,
    synced: synced ?? this.synced,
    version: version ?? this.version,
    deleted: deleted ?? this.deleted,
    voidReason: voidReason.present ? voidReason.value : this.voidReason,
    phone: phone ?? this.phone,
    party: party ?? this.party,
    writer: writer ?? this.writer,
    loanId: loanId.present ? loanId.value : this.loanId,
    loanEventId: loanEventId.present ? loanEventId.value : this.loanEventId,
  );
  TxnRow copyWithCompanion(TransactionsCompanion data) {
    return TxnRow(
      id: data.id.present ? data.id.value : this.id,
      txnType: data.txnType.present ? data.txnType.value : this.txnType,
      amountPaisa: data.amountPaisa.present
          ? data.amountPaisa.value
          : this.amountPaisa,
      date: data.date.present ? data.date.value : this.date,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      synced: data.synced.present ? data.synced.value : this.synced,
      version: data.version.present ? data.version.value : this.version,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
      voidReason: data.voidReason.present
          ? data.voidReason.value
          : this.voidReason,
      phone: data.phone.present ? data.phone.value : this.phone,
      party: data.party.present ? data.party.value : this.party,
      writer: data.writer.present ? data.writer.value : this.writer,
      loanId: data.loanId.present ? data.loanId.value : this.loanId,
      loanEventId: data.loanEventId.present
          ? data.loanEventId.value
          : this.loanEventId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TxnRow(')
          ..write('id: $id, ')
          ..write('txnType: $txnType, ')
          ..write('amountPaisa: $amountPaisa, ')
          ..write('date: $date, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('synced: $synced, ')
          ..write('version: $version, ')
          ..write('deleted: $deleted, ')
          ..write('voidReason: $voidReason, ')
          ..write('phone: $phone, ')
          ..write('party: $party, ')
          ..write('writer: $writer, ')
          ..write('loanId: $loanId, ')
          ..write('loanEventId: $loanEventId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    txnType,
    amountPaisa,
    date,
    status,
    createdAt,
    updatedAt,
    deviceId,
    synced,
    version,
    deleted,
    voidReason,
    phone,
    party,
    writer,
    loanId,
    loanEventId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TxnRow &&
          other.id == this.id &&
          other.txnType == this.txnType &&
          other.amountPaisa == this.amountPaisa &&
          other.date == this.date &&
          other.status == this.status &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deviceId == this.deviceId &&
          other.synced == this.synced &&
          other.version == this.version &&
          other.deleted == this.deleted &&
          other.voidReason == this.voidReason &&
          other.phone == this.phone &&
          other.party == this.party &&
          other.writer == this.writer &&
          other.loanId == this.loanId &&
          other.loanEventId == this.loanEventId);
}

class TransactionsCompanion extends UpdateCompanion<TxnRow> {
  final Value<String> id;
  final Value<String> txnType;
  final Value<int> amountPaisa;
  final Value<String> date;
  final Value<String> status;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<String> deviceId;
  final Value<bool> synced;
  final Value<int> version;
  final Value<bool> deleted;
  final Value<String?> voidReason;
  final Value<String> phone;
  final Value<String> party;
  final Value<String> writer;
  final Value<String?> loanId;
  final Value<String?> loanEventId;
  final Value<int> rowid;
  const TransactionsCompanion({
    this.id = const Value.absent(),
    this.txnType = const Value.absent(),
    this.amountPaisa = const Value.absent(),
    this.date = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.synced = const Value.absent(),
    this.version = const Value.absent(),
    this.deleted = const Value.absent(),
    this.voidReason = const Value.absent(),
    this.phone = const Value.absent(),
    this.party = const Value.absent(),
    this.writer = const Value.absent(),
    this.loanId = const Value.absent(),
    this.loanEventId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionsCompanion.insert({
    required String id,
    required String txnType,
    required int amountPaisa,
    required String date,
    this.status = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    required String deviceId,
    this.synced = const Value.absent(),
    this.version = const Value.absent(),
    this.deleted = const Value.absent(),
    this.voidReason = const Value.absent(),
    this.phone = const Value.absent(),
    this.party = const Value.absent(),
    this.writer = const Value.absent(),
    this.loanId = const Value.absent(),
    this.loanEventId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       txnType = Value(txnType),
       amountPaisa = Value(amountPaisa),
       date = Value(date),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       deviceId = Value(deviceId);
  static Insertable<TxnRow> custom({
    Expression<String>? id,
    Expression<String>? txnType,
    Expression<int>? amountPaisa,
    Expression<String>? date,
    Expression<String>? status,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<String>? deviceId,
    Expression<bool>? synced,
    Expression<int>? version,
    Expression<bool>? deleted,
    Expression<String>? voidReason,
    Expression<String>? phone,
    Expression<String>? party,
    Expression<String>? writer,
    Expression<String>? loanId,
    Expression<String>? loanEventId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (txnType != null) 'txn_type': txnType,
      if (amountPaisa != null) 'amount_paisa': amountPaisa,
      if (date != null) 'date': date,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deviceId != null) 'device_id': deviceId,
      if (synced != null) 'synced': synced,
      if (version != null) 'version': version,
      if (deleted != null) 'deleted': deleted,
      if (voidReason != null) 'void_reason': voidReason,
      if (phone != null) 'phone': phone,
      if (party != null) 'party': party,
      if (writer != null) 'writer': writer,
      if (loanId != null) 'loan_id': loanId,
      if (loanEventId != null) 'loan_event_id': loanEventId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionsCompanion copyWith({
    Value<String>? id,
    Value<String>? txnType,
    Value<int>? amountPaisa,
    Value<String>? date,
    Value<String>? status,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<String>? deviceId,
    Value<bool>? synced,
    Value<int>? version,
    Value<bool>? deleted,
    Value<String?>? voidReason,
    Value<String>? phone,
    Value<String>? party,
    Value<String>? writer,
    Value<String?>? loanId,
    Value<String?>? loanEventId,
    Value<int>? rowid,
  }) {
    return TransactionsCompanion(
      id: id ?? this.id,
      txnType: txnType ?? this.txnType,
      amountPaisa: amountPaisa ?? this.amountPaisa,
      date: date ?? this.date,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deviceId: deviceId ?? this.deviceId,
      synced: synced ?? this.synced,
      version: version ?? this.version,
      deleted: deleted ?? this.deleted,
      voidReason: voidReason ?? this.voidReason,
      phone: phone ?? this.phone,
      party: party ?? this.party,
      writer: writer ?? this.writer,
      loanId: loanId ?? this.loanId,
      loanEventId: loanEventId ?? this.loanEventId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (txnType.present) {
      map['txn_type'] = Variable<String>(txnType.value);
    }
    if (amountPaisa.present) {
      map['amount_paisa'] = Variable<int>(amountPaisa.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (synced.present) {
      map['synced'] = Variable<bool>(synced.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (voidReason.present) {
      map['void_reason'] = Variable<String>(voidReason.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (party.present) {
      map['party'] = Variable<String>(party.value);
    }
    if (writer.present) {
      map['writer'] = Variable<String>(writer.value);
    }
    if (loanId.present) {
      map['loan_id'] = Variable<String>(loanId.value);
    }
    if (loanEventId.present) {
      map['loan_event_id'] = Variable<String>(loanEventId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionsCompanion(')
          ..write('id: $id, ')
          ..write('txnType: $txnType, ')
          ..write('amountPaisa: $amountPaisa, ')
          ..write('date: $date, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('synced: $synced, ')
          ..write('version: $version, ')
          ..write('deleted: $deleted, ')
          ..write('voidReason: $voidReason, ')
          ..write('phone: $phone, ')
          ..write('party: $party, ')
          ..write('writer: $writer, ')
          ..write('loanId: $loanId, ')
          ..write('loanEventId: $loanEventId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TxnLegsTable extends TxnLegs with TableInfo<$TxnLegsTable, LegRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TxnLegsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _txnIdMeta = const VerificationMeta('txnId');
  @override
  late final GeneratedColumn<String> txnId = GeneratedColumn<String>(
    'txn_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pocketIdMeta = const VerificationMeta(
    'pocketId',
  );
  @override
  late final GeneratedColumn<String> pocketId = GeneratedColumn<String>(
    'pocket_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaisaMeta = const VerificationMeta(
    'amountPaisa',
  );
  @override
  late final GeneratedColumn<int> amountPaisa = GeneratedColumn<int>(
    'amount_paisa',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, txnId, pocketId, amountPaisa];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'txn_legs';
  @override
  VerificationContext validateIntegrity(
    Insertable<LegRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('txn_id')) {
      context.handle(
        _txnIdMeta,
        txnId.isAcceptableOrUnknown(data['txn_id']!, _txnIdMeta),
      );
    } else if (isInserting) {
      context.missing(_txnIdMeta);
    }
    if (data.containsKey('pocket_id')) {
      context.handle(
        _pocketIdMeta,
        pocketId.isAcceptableOrUnknown(data['pocket_id']!, _pocketIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pocketIdMeta);
    }
    if (data.containsKey('amount_paisa')) {
      context.handle(
        _amountPaisaMeta,
        amountPaisa.isAcceptableOrUnknown(
          data['amount_paisa']!,
          _amountPaisaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaisaMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LegRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LegRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      txnId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}txn_id'],
      )!,
      pocketId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pocket_id'],
      )!,
      amountPaisa: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paisa'],
      )!,
    );
  }

  @override
  $TxnLegsTable createAlias(String alias) {
    return $TxnLegsTable(attachedDatabase, alias);
  }
}

class LegRow extends DataClass implements Insertable<LegRow> {
  final String id;
  final String txnId;
  final String pocketId;
  final int amountPaisa;
  const LegRow({
    required this.id,
    required this.txnId,
    required this.pocketId,
    required this.amountPaisa,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['txn_id'] = Variable<String>(txnId);
    map['pocket_id'] = Variable<String>(pocketId);
    map['amount_paisa'] = Variable<int>(amountPaisa);
    return map;
  }

  TxnLegsCompanion toCompanion(bool nullToAbsent) {
    return TxnLegsCompanion(
      id: Value(id),
      txnId: Value(txnId),
      pocketId: Value(pocketId),
      amountPaisa: Value(amountPaisa),
    );
  }

  factory LegRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LegRow(
      id: serializer.fromJson<String>(json['id']),
      txnId: serializer.fromJson<String>(json['txnId']),
      pocketId: serializer.fromJson<String>(json['pocketId']),
      amountPaisa: serializer.fromJson<int>(json['amountPaisa']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'txnId': serializer.toJson<String>(txnId),
      'pocketId': serializer.toJson<String>(pocketId),
      'amountPaisa': serializer.toJson<int>(amountPaisa),
    };
  }

  LegRow copyWith({
    String? id,
    String? txnId,
    String? pocketId,
    int? amountPaisa,
  }) => LegRow(
    id: id ?? this.id,
    txnId: txnId ?? this.txnId,
    pocketId: pocketId ?? this.pocketId,
    amountPaisa: amountPaisa ?? this.amountPaisa,
  );
  LegRow copyWithCompanion(TxnLegsCompanion data) {
    return LegRow(
      id: data.id.present ? data.id.value : this.id,
      txnId: data.txnId.present ? data.txnId.value : this.txnId,
      pocketId: data.pocketId.present ? data.pocketId.value : this.pocketId,
      amountPaisa: data.amountPaisa.present
          ? data.amountPaisa.value
          : this.amountPaisa,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LegRow(')
          ..write('id: $id, ')
          ..write('txnId: $txnId, ')
          ..write('pocketId: $pocketId, ')
          ..write('amountPaisa: $amountPaisa')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, txnId, pocketId, amountPaisa);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LegRow &&
          other.id == this.id &&
          other.txnId == this.txnId &&
          other.pocketId == this.pocketId &&
          other.amountPaisa == this.amountPaisa);
}

class TxnLegsCompanion extends UpdateCompanion<LegRow> {
  final Value<String> id;
  final Value<String> txnId;
  final Value<String> pocketId;
  final Value<int> amountPaisa;
  final Value<int> rowid;
  const TxnLegsCompanion({
    this.id = const Value.absent(),
    this.txnId = const Value.absent(),
    this.pocketId = const Value.absent(),
    this.amountPaisa = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TxnLegsCompanion.insert({
    required String id,
    required String txnId,
    required String pocketId,
    required int amountPaisa,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       txnId = Value(txnId),
       pocketId = Value(pocketId),
       amountPaisa = Value(amountPaisa);
  static Insertable<LegRow> custom({
    Expression<String>? id,
    Expression<String>? txnId,
    Expression<String>? pocketId,
    Expression<int>? amountPaisa,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (txnId != null) 'txn_id': txnId,
      if (pocketId != null) 'pocket_id': pocketId,
      if (amountPaisa != null) 'amount_paisa': amountPaisa,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TxnLegsCompanion copyWith({
    Value<String>? id,
    Value<String>? txnId,
    Value<String>? pocketId,
    Value<int>? amountPaisa,
    Value<int>? rowid,
  }) {
    return TxnLegsCompanion(
      id: id ?? this.id,
      txnId: txnId ?? this.txnId,
      pocketId: pocketId ?? this.pocketId,
      amountPaisa: amountPaisa ?? this.amountPaisa,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (txnId.present) {
      map['txn_id'] = Variable<String>(txnId.value);
    }
    if (pocketId.present) {
      map['pocket_id'] = Variable<String>(pocketId.value);
    }
    if (amountPaisa.present) {
      map['amount_paisa'] = Variable<int>(amountPaisa.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TxnLegsCompanion(')
          ..write('id: $id, ')
          ..write('txnId: $txnId, ')
          ..write('pocketId: $pocketId, ')
          ..write('amountPaisa: $amountPaisa, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PeopleTable extends People with TableInfo<$PeopleTable, PersonRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PeopleTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _writerMeta = const VerificationMeta('writer');
  @override
  late final GeneratedColumn<String> writer = GeneratedColumn<String>(
    'writer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedMeta = const VerificationMeta('synced');
  @override
  late final GeneratedColumn<bool> synced = GeneratedColumn<bool>(
    'synced',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("synced" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    phone,
    writer,
    createdAt,
    synced,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'people';
  @override
  VerificationContext validateIntegrity(
    Insertable<PersonRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('writer')) {
      context.handle(
        _writerMeta,
        writer.isAcceptableOrUnknown(data['writer']!, _writerMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('synced')) {
      context.handle(
        _syncedMeta,
        synced.isAcceptableOrUnknown(data['synced']!, _syncedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PersonRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PersonRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      )!,
      writer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}writer'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      synced: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}synced'],
      )!,
    );
  }

  @override
  $PeopleTable createAlias(String alias) {
    return $PeopleTable(attachedDatabase, alias);
  }
}

class PersonRow extends DataClass implements Insertable<PersonRow> {
  final String id;
  final String name;
  final String phone;
  final String writer;
  final int createdAt;
  final bool synced;
  const PersonRow({
    required this.id,
    required this.name,
    required this.phone,
    required this.writer,
    required this.createdAt,
    required this.synced,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['phone'] = Variable<String>(phone);
    map['writer'] = Variable<String>(writer);
    map['created_at'] = Variable<int>(createdAt);
    map['synced'] = Variable<bool>(synced);
    return map;
  }

  PeopleCompanion toCompanion(bool nullToAbsent) {
    return PeopleCompanion(
      id: Value(id),
      name: Value(name),
      phone: Value(phone),
      writer: Value(writer),
      createdAt: Value(createdAt),
      synced: Value(synced),
    );
  }

  factory PersonRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PersonRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String>(json['phone']),
      writer: serializer.fromJson<String>(json['writer']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      synced: serializer.fromJson<bool>(json['synced']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String>(phone),
      'writer': serializer.toJson<String>(writer),
      'createdAt': serializer.toJson<int>(createdAt),
      'synced': serializer.toJson<bool>(synced),
    };
  }

  PersonRow copyWith({
    String? id,
    String? name,
    String? phone,
    String? writer,
    int? createdAt,
    bool? synced,
  }) => PersonRow(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    writer: writer ?? this.writer,
    createdAt: createdAt ?? this.createdAt,
    synced: synced ?? this.synced,
  );
  PersonRow copyWithCompanion(PeopleCompanion data) {
    return PersonRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      writer: data.writer.present ? data.writer.value : this.writer,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      synced: data.synced.present ? data.synced.value : this.synced,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PersonRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('writer: $writer, ')
          ..write('createdAt: $createdAt, ')
          ..write('synced: $synced')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, phone, writer, createdAt, synced);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PersonRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.writer == this.writer &&
          other.createdAt == this.createdAt &&
          other.synced == this.synced);
}

class PeopleCompanion extends UpdateCompanion<PersonRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> phone;
  final Value<String> writer;
  final Value<int> createdAt;
  final Value<bool> synced;
  final Value<int> rowid;
  const PeopleCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.writer = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.synced = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PeopleCompanion.insert({
    required String id,
    required String name,
    this.phone = const Value.absent(),
    this.writer = const Value.absent(),
    required int createdAt,
    this.synced = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<PersonRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? writer,
    Expression<int>? createdAt,
    Expression<bool>? synced,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (writer != null) 'writer': writer,
      if (createdAt != null) 'created_at': createdAt,
      if (synced != null) 'synced': synced,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PeopleCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? phone,
    Value<String>? writer,
    Value<int>? createdAt,
    Value<bool>? synced,
    Value<int>? rowid,
  }) {
    return PeopleCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      writer: writer ?? this.writer,
      createdAt: createdAt ?? this.createdAt,
      synced: synced ?? this.synced,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (writer.present) {
      map['writer'] = Variable<String>(writer.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (synced.present) {
      map['synced'] = Variable<bool>(synced.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PeopleCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('writer: $writer, ')
          ..write('createdAt: $createdAt, ')
          ..write('synced: $synced, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LoansTable extends Loans with TableInfo<$LoansTable, LoanRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LoansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directionMeta = const VerificationMeta(
    'direction',
  );
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _principalPaisaMeta = const VerificationMeta(
    'principalPaisa',
  );
  @override
  late final GeneratedColumn<int> principalPaisa = GeneratedColumn<int>(
    'principal_paisa',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pocketIdMeta = const VerificationMeta(
    'pocketId',
  );
  @override
  late final GeneratedColumn<String> pocketId = GeneratedColumn<String>(
    'pocket_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _openedAtMeta = const VerificationMeta(
    'openedAt',
  );
  @override
  late final GeneratedColumn<int> openedAt = GeneratedColumn<int>(
    'opened_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueAtMeta = const VerificationMeta('dueAt');
  @override
  late final GeneratedColumn<int> dueAt = GeneratedColumn<int>(
    'due_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('open'),
  );
  static const VerificationMeta _syncedMeta = const VerificationMeta('synced');
  @override
  late final GeneratedColumn<bool> synced = GeneratedColumn<bool>(
    'synced',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("synced" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _writerMeta = const VerificationMeta('writer');
  @override
  late final GeneratedColumn<String> writer = GeneratedColumn<String>(
    'writer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    personId,
    direction,
    principalPaisa,
    pocketId,
    openedAt,
    dueAt,
    status,
    synced,
    writer,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'loans';
  @override
  VerificationContext validateIntegrity(
    Insertable<LoanRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    } else if (isInserting) {
      context.missing(_personIdMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(
        _directionMeta,
        direction.isAcceptableOrUnknown(data['direction']!, _directionMeta),
      );
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('principal_paisa')) {
      context.handle(
        _principalPaisaMeta,
        principalPaisa.isAcceptableOrUnknown(
          data['principal_paisa']!,
          _principalPaisaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_principalPaisaMeta);
    }
    if (data.containsKey('pocket_id')) {
      context.handle(
        _pocketIdMeta,
        pocketId.isAcceptableOrUnknown(data['pocket_id']!, _pocketIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pocketIdMeta);
    }
    if (data.containsKey('opened_at')) {
      context.handle(
        _openedAtMeta,
        openedAt.isAcceptableOrUnknown(data['opened_at']!, _openedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_openedAtMeta);
    }
    if (data.containsKey('due_at')) {
      context.handle(
        _dueAtMeta,
        dueAt.isAcceptableOrUnknown(data['due_at']!, _dueAtMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('synced')) {
      context.handle(
        _syncedMeta,
        synced.isAcceptableOrUnknown(data['synced']!, _syncedMeta),
      );
    }
    if (data.containsKey('writer')) {
      context.handle(
        _writerMeta,
        writer.isAcceptableOrUnknown(data['writer']!, _writerMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LoanRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LoanRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      )!,
      direction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direction'],
      )!,
      principalPaisa: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}principal_paisa'],
      )!,
      pocketId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pocket_id'],
      )!,
      openedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opened_at'],
      )!,
      dueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}due_at'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      synced: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}synced'],
      )!,
      writer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}writer'],
      )!,
    );
  }

  @override
  $LoansTable createAlias(String alias) {
    return $LoansTable(attachedDatabase, alias);
  }
}

class LoanRow extends DataClass implements Insertable<LoanRow> {
  final String id;
  final String personId;
  final String direction;
  final int principalPaisa;
  final String pocketId;
  final int openedAt;
  final int? dueAt;
  final String status;
  final bool synced;
  final String writer;
  const LoanRow({
    required this.id,
    required this.personId,
    required this.direction,
    required this.principalPaisa,
    required this.pocketId,
    required this.openedAt,
    this.dueAt,
    required this.status,
    required this.synced,
    required this.writer,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['person_id'] = Variable<String>(personId);
    map['direction'] = Variable<String>(direction);
    map['principal_paisa'] = Variable<int>(principalPaisa);
    map['pocket_id'] = Variable<String>(pocketId);
    map['opened_at'] = Variable<int>(openedAt);
    if (!nullToAbsent || dueAt != null) {
      map['due_at'] = Variable<int>(dueAt);
    }
    map['status'] = Variable<String>(status);
    map['synced'] = Variable<bool>(synced);
    map['writer'] = Variable<String>(writer);
    return map;
  }

  LoansCompanion toCompanion(bool nullToAbsent) {
    return LoansCompanion(
      id: Value(id),
      personId: Value(personId),
      direction: Value(direction),
      principalPaisa: Value(principalPaisa),
      pocketId: Value(pocketId),
      openedAt: Value(openedAt),
      dueAt: dueAt == null && nullToAbsent
          ? const Value.absent()
          : Value(dueAt),
      status: Value(status),
      synced: Value(synced),
      writer: Value(writer),
    );
  }

  factory LoanRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LoanRow(
      id: serializer.fromJson<String>(json['id']),
      personId: serializer.fromJson<String>(json['personId']),
      direction: serializer.fromJson<String>(json['direction']),
      principalPaisa: serializer.fromJson<int>(json['principalPaisa']),
      pocketId: serializer.fromJson<String>(json['pocketId']),
      openedAt: serializer.fromJson<int>(json['openedAt']),
      dueAt: serializer.fromJson<int?>(json['dueAt']),
      status: serializer.fromJson<String>(json['status']),
      synced: serializer.fromJson<bool>(json['synced']),
      writer: serializer.fromJson<String>(json['writer']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'personId': serializer.toJson<String>(personId),
      'direction': serializer.toJson<String>(direction),
      'principalPaisa': serializer.toJson<int>(principalPaisa),
      'pocketId': serializer.toJson<String>(pocketId),
      'openedAt': serializer.toJson<int>(openedAt),
      'dueAt': serializer.toJson<int?>(dueAt),
      'status': serializer.toJson<String>(status),
      'synced': serializer.toJson<bool>(synced),
      'writer': serializer.toJson<String>(writer),
    };
  }

  LoanRow copyWith({
    String? id,
    String? personId,
    String? direction,
    int? principalPaisa,
    String? pocketId,
    int? openedAt,
    Value<int?> dueAt = const Value.absent(),
    String? status,
    bool? synced,
    String? writer,
  }) => LoanRow(
    id: id ?? this.id,
    personId: personId ?? this.personId,
    direction: direction ?? this.direction,
    principalPaisa: principalPaisa ?? this.principalPaisa,
    pocketId: pocketId ?? this.pocketId,
    openedAt: openedAt ?? this.openedAt,
    dueAt: dueAt.present ? dueAt.value : this.dueAt,
    status: status ?? this.status,
    synced: synced ?? this.synced,
    writer: writer ?? this.writer,
  );
  LoanRow copyWithCompanion(LoansCompanion data) {
    return LoanRow(
      id: data.id.present ? data.id.value : this.id,
      personId: data.personId.present ? data.personId.value : this.personId,
      direction: data.direction.present ? data.direction.value : this.direction,
      principalPaisa: data.principalPaisa.present
          ? data.principalPaisa.value
          : this.principalPaisa,
      pocketId: data.pocketId.present ? data.pocketId.value : this.pocketId,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
      dueAt: data.dueAt.present ? data.dueAt.value : this.dueAt,
      status: data.status.present ? data.status.value : this.status,
      synced: data.synced.present ? data.synced.value : this.synced,
      writer: data.writer.present ? data.writer.value : this.writer,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LoanRow(')
          ..write('id: $id, ')
          ..write('personId: $personId, ')
          ..write('direction: $direction, ')
          ..write('principalPaisa: $principalPaisa, ')
          ..write('pocketId: $pocketId, ')
          ..write('openedAt: $openedAt, ')
          ..write('dueAt: $dueAt, ')
          ..write('status: $status, ')
          ..write('synced: $synced, ')
          ..write('writer: $writer')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    personId,
    direction,
    principalPaisa,
    pocketId,
    openedAt,
    dueAt,
    status,
    synced,
    writer,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LoanRow &&
          other.id == this.id &&
          other.personId == this.personId &&
          other.direction == this.direction &&
          other.principalPaisa == this.principalPaisa &&
          other.pocketId == this.pocketId &&
          other.openedAt == this.openedAt &&
          other.dueAt == this.dueAt &&
          other.status == this.status &&
          other.synced == this.synced &&
          other.writer == this.writer);
}

class LoansCompanion extends UpdateCompanion<LoanRow> {
  final Value<String> id;
  final Value<String> personId;
  final Value<String> direction;
  final Value<int> principalPaisa;
  final Value<String> pocketId;
  final Value<int> openedAt;
  final Value<int?> dueAt;
  final Value<String> status;
  final Value<bool> synced;
  final Value<String> writer;
  final Value<int> rowid;
  const LoansCompanion({
    this.id = const Value.absent(),
    this.personId = const Value.absent(),
    this.direction = const Value.absent(),
    this.principalPaisa = const Value.absent(),
    this.pocketId = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.status = const Value.absent(),
    this.synced = const Value.absent(),
    this.writer = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LoansCompanion.insert({
    required String id,
    required String personId,
    required String direction,
    required int principalPaisa,
    required String pocketId,
    required int openedAt,
    this.dueAt = const Value.absent(),
    this.status = const Value.absent(),
    this.synced = const Value.absent(),
    this.writer = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       personId = Value(personId),
       direction = Value(direction),
       principalPaisa = Value(principalPaisa),
       pocketId = Value(pocketId),
       openedAt = Value(openedAt);
  static Insertable<LoanRow> custom({
    Expression<String>? id,
    Expression<String>? personId,
    Expression<String>? direction,
    Expression<int>? principalPaisa,
    Expression<String>? pocketId,
    Expression<int>? openedAt,
    Expression<int>? dueAt,
    Expression<String>? status,
    Expression<bool>? synced,
    Expression<String>? writer,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (personId != null) 'person_id': personId,
      if (direction != null) 'direction': direction,
      if (principalPaisa != null) 'principal_paisa': principalPaisa,
      if (pocketId != null) 'pocket_id': pocketId,
      if (openedAt != null) 'opened_at': openedAt,
      if (dueAt != null) 'due_at': dueAt,
      if (status != null) 'status': status,
      if (synced != null) 'synced': synced,
      if (writer != null) 'writer': writer,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LoansCompanion copyWith({
    Value<String>? id,
    Value<String>? personId,
    Value<String>? direction,
    Value<int>? principalPaisa,
    Value<String>? pocketId,
    Value<int>? openedAt,
    Value<int?>? dueAt,
    Value<String>? status,
    Value<bool>? synced,
    Value<String>? writer,
    Value<int>? rowid,
  }) {
    return LoansCompanion(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      direction: direction ?? this.direction,
      principalPaisa: principalPaisa ?? this.principalPaisa,
      pocketId: pocketId ?? this.pocketId,
      openedAt: openedAt ?? this.openedAt,
      dueAt: dueAt ?? this.dueAt,
      status: status ?? this.status,
      synced: synced ?? this.synced,
      writer: writer ?? this.writer,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (principalPaisa.present) {
      map['principal_paisa'] = Variable<int>(principalPaisa.value);
    }
    if (pocketId.present) {
      map['pocket_id'] = Variable<String>(pocketId.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<int>(openedAt.value);
    }
    if (dueAt.present) {
      map['due_at'] = Variable<int>(dueAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (synced.present) {
      map['synced'] = Variable<bool>(synced.value);
    }
    if (writer.present) {
      map['writer'] = Variable<String>(writer.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LoansCompanion(')
          ..write('id: $id, ')
          ..write('personId: $personId, ')
          ..write('direction: $direction, ')
          ..write('principalPaisa: $principalPaisa, ')
          ..write('pocketId: $pocketId, ')
          ..write('openedAt: $openedAt, ')
          ..write('dueAt: $dueAt, ')
          ..write('status: $status, ')
          ..write('synced: $synced, ')
          ..write('writer: $writer, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LoanEventsTable extends LoanEvents
    with TableInfo<$LoanEventsTable, LoanEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LoanEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _loanIdMeta = const VerificationMeta('loanId');
  @override
  late final GeneratedColumn<String> loanId = GeneratedColumn<String>(
    'loan_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaisaMeta = const VerificationMeta(
    'amountPaisa',
  );
  @override
  late final GeneratedColumn<int> amountPaisa = GeneratedColumn<int>(
    'amount_paisa',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncedMeta = const VerificationMeta('synced');
  @override
  late final GeneratedColumn<bool> synced = GeneratedColumn<bool>(
    'synced',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("synced" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _writerMeta = const VerificationMeta('writer');
  @override
  late final GeneratedColumn<String> writer = GeneratedColumn<String>(
    'writer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    loanId,
    type,
    amountPaisa,
    at,
    note,
    synced,
    writer,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'loan_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<LoanEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('loan_id')) {
      context.handle(
        _loanIdMeta,
        loanId.isAcceptableOrUnknown(data['loan_id']!, _loanIdMeta),
      );
    } else if (isInserting) {
      context.missing(_loanIdMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('amount_paisa')) {
      context.handle(
        _amountPaisaMeta,
        amountPaisa.isAcceptableOrUnknown(
          data['amount_paisa']!,
          _amountPaisaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountPaisaMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('synced')) {
      context.handle(
        _syncedMeta,
        synced.isAcceptableOrUnknown(data['synced']!, _syncedMeta),
      );
    }
    if (data.containsKey('writer')) {
      context.handle(
        _writerMeta,
        writer.isAcceptableOrUnknown(data['writer']!, _writerMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LoanEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LoanEventRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      loanId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}loan_id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      amountPaisa: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_paisa'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      synced: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}synced'],
      )!,
      writer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}writer'],
      )!,
    );
  }

  @override
  $LoanEventsTable createAlias(String alias) {
    return $LoanEventsTable(attachedDatabase, alias);
  }
}

class LoanEventRow extends DataClass implements Insertable<LoanEventRow> {
  final String id;
  final String loanId;
  final String type;
  final int amountPaisa;
  final int at;
  final String? note;
  final bool synced;
  final String writer;
  const LoanEventRow({
    required this.id,
    required this.loanId,
    required this.type,
    required this.amountPaisa,
    required this.at,
    this.note,
    required this.synced,
    required this.writer,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['loan_id'] = Variable<String>(loanId);
    map['type'] = Variable<String>(type);
    map['amount_paisa'] = Variable<int>(amountPaisa);
    map['at'] = Variable<int>(at);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['synced'] = Variable<bool>(synced);
    map['writer'] = Variable<String>(writer);
    return map;
  }

  LoanEventsCompanion toCompanion(bool nullToAbsent) {
    return LoanEventsCompanion(
      id: Value(id),
      loanId: Value(loanId),
      type: Value(type),
      amountPaisa: Value(amountPaisa),
      at: Value(at),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      synced: Value(synced),
      writer: Value(writer),
    );
  }

  factory LoanEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LoanEventRow(
      id: serializer.fromJson<String>(json['id']),
      loanId: serializer.fromJson<String>(json['loanId']),
      type: serializer.fromJson<String>(json['type']),
      amountPaisa: serializer.fromJson<int>(json['amountPaisa']),
      at: serializer.fromJson<int>(json['at']),
      note: serializer.fromJson<String?>(json['note']),
      synced: serializer.fromJson<bool>(json['synced']),
      writer: serializer.fromJson<String>(json['writer']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'loanId': serializer.toJson<String>(loanId),
      'type': serializer.toJson<String>(type),
      'amountPaisa': serializer.toJson<int>(amountPaisa),
      'at': serializer.toJson<int>(at),
      'note': serializer.toJson<String?>(note),
      'synced': serializer.toJson<bool>(synced),
      'writer': serializer.toJson<String>(writer),
    };
  }

  LoanEventRow copyWith({
    String? id,
    String? loanId,
    String? type,
    int? amountPaisa,
    int? at,
    Value<String?> note = const Value.absent(),
    bool? synced,
    String? writer,
  }) => LoanEventRow(
    id: id ?? this.id,
    loanId: loanId ?? this.loanId,
    type: type ?? this.type,
    amountPaisa: amountPaisa ?? this.amountPaisa,
    at: at ?? this.at,
    note: note.present ? note.value : this.note,
    synced: synced ?? this.synced,
    writer: writer ?? this.writer,
  );
  LoanEventRow copyWithCompanion(LoanEventsCompanion data) {
    return LoanEventRow(
      id: data.id.present ? data.id.value : this.id,
      loanId: data.loanId.present ? data.loanId.value : this.loanId,
      type: data.type.present ? data.type.value : this.type,
      amountPaisa: data.amountPaisa.present
          ? data.amountPaisa.value
          : this.amountPaisa,
      at: data.at.present ? data.at.value : this.at,
      note: data.note.present ? data.note.value : this.note,
      synced: data.synced.present ? data.synced.value : this.synced,
      writer: data.writer.present ? data.writer.value : this.writer,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LoanEventRow(')
          ..write('id: $id, ')
          ..write('loanId: $loanId, ')
          ..write('type: $type, ')
          ..write('amountPaisa: $amountPaisa, ')
          ..write('at: $at, ')
          ..write('note: $note, ')
          ..write('synced: $synced, ')
          ..write('writer: $writer')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, loanId, type, amountPaisa, at, note, synced, writer);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LoanEventRow &&
          other.id == this.id &&
          other.loanId == this.loanId &&
          other.type == this.type &&
          other.amountPaisa == this.amountPaisa &&
          other.at == this.at &&
          other.note == this.note &&
          other.synced == this.synced &&
          other.writer == this.writer);
}

class LoanEventsCompanion extends UpdateCompanion<LoanEventRow> {
  final Value<String> id;
  final Value<String> loanId;
  final Value<String> type;
  final Value<int> amountPaisa;
  final Value<int> at;
  final Value<String?> note;
  final Value<bool> synced;
  final Value<String> writer;
  final Value<int> rowid;
  const LoanEventsCompanion({
    this.id = const Value.absent(),
    this.loanId = const Value.absent(),
    this.type = const Value.absent(),
    this.amountPaisa = const Value.absent(),
    this.at = const Value.absent(),
    this.note = const Value.absent(),
    this.synced = const Value.absent(),
    this.writer = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LoanEventsCompanion.insert({
    required String id,
    required String loanId,
    required String type,
    required int amountPaisa,
    required int at,
    this.note = const Value.absent(),
    this.synced = const Value.absent(),
    this.writer = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       loanId = Value(loanId),
       type = Value(type),
       amountPaisa = Value(amountPaisa),
       at = Value(at);
  static Insertable<LoanEventRow> custom({
    Expression<String>? id,
    Expression<String>? loanId,
    Expression<String>? type,
    Expression<int>? amountPaisa,
    Expression<int>? at,
    Expression<String>? note,
    Expression<bool>? synced,
    Expression<String>? writer,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (loanId != null) 'loan_id': loanId,
      if (type != null) 'type': type,
      if (amountPaisa != null) 'amount_paisa': amountPaisa,
      if (at != null) 'at': at,
      if (note != null) 'note': note,
      if (synced != null) 'synced': synced,
      if (writer != null) 'writer': writer,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LoanEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? loanId,
    Value<String>? type,
    Value<int>? amountPaisa,
    Value<int>? at,
    Value<String?>? note,
    Value<bool>? synced,
    Value<String>? writer,
    Value<int>? rowid,
  }) {
    return LoanEventsCompanion(
      id: id ?? this.id,
      loanId: loanId ?? this.loanId,
      type: type ?? this.type,
      amountPaisa: amountPaisa ?? this.amountPaisa,
      at: at ?? this.at,
      note: note ?? this.note,
      synced: synced ?? this.synced,
      writer: writer ?? this.writer,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (loanId.present) {
      map['loan_id'] = Variable<String>(loanId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (amountPaisa.present) {
      map['amount_paisa'] = Variable<int>(amountPaisa.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (synced.present) {
      map['synced'] = Variable<bool>(synced.value);
    }
    if (writer.present) {
      map['writer'] = Variable<String>(writer.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LoanEventsCompanion(')
          ..write('id: $id, ')
          ..write('loanId: $loanId, ')
          ..write('type: $type, ')
          ..write('amountPaisa: $amountPaisa, ')
          ..write('at: $at, ')
          ..write('note: $note, ')
          ..write('synced: $synced, ')
          ..write('writer: $writer, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionTable extends Session with TableInfo<$SessionTable, SessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('main'),
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shopIdMeta = const VerificationMeta('shopId');
  @override
  late final GeneratedColumn<String> shopId = GeneratedColumn<String>(
    'shop_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _shopNameMeta = const VerificationMeta(
    'shopName',
  );
  @override
  late final GeneratedColumn<String> shopName = GeneratedColumn<String>(
    'shop_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    role,
    userId,
    shopId,
    name,
    phone,
    shopName,
    deviceId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('shop_id')) {
      context.handle(
        _shopIdMeta,
        shopId.isAcceptableOrUnknown(data['shop_id']!, _shopIdMeta),
      );
    } else if (isInserting) {
      context.missing(_shopIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('shop_name')) {
      context.handle(
        _shopNameMeta,
        shopName.isAcceptableOrUnknown(data['shop_name']!, _shopNameMeta),
      );
    } else if (isInserting) {
      context.missing(_shopNameMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      shopId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shop_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      )!,
      shopName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shop_name'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
    );
  }

  @override
  $SessionTable createAlias(String alias) {
    return $SessionTable(attachedDatabase, alias);
  }
}

class SessionRow extends DataClass implements Insertable<SessionRow> {
  final String id;
  final String role;
  final String userId;
  final String shopId;
  final String name;
  final String phone;
  final String shopName;
  final String deviceId;
  const SessionRow({
    required this.id,
    required this.role,
    required this.userId,
    required this.shopId,
    required this.name,
    required this.phone,
    required this.shopName,
    required this.deviceId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['role'] = Variable<String>(role);
    map['user_id'] = Variable<String>(userId);
    map['shop_id'] = Variable<String>(shopId);
    map['name'] = Variable<String>(name);
    map['phone'] = Variable<String>(phone);
    map['shop_name'] = Variable<String>(shopName);
    map['device_id'] = Variable<String>(deviceId);
    return map;
  }

  SessionCompanion toCompanion(bool nullToAbsent) {
    return SessionCompanion(
      id: Value(id),
      role: Value(role),
      userId: Value(userId),
      shopId: Value(shopId),
      name: Value(name),
      phone: Value(phone),
      shopName: Value(shopName),
      deviceId: Value(deviceId),
    );
  }

  factory SessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionRow(
      id: serializer.fromJson<String>(json['id']),
      role: serializer.fromJson<String>(json['role']),
      userId: serializer.fromJson<String>(json['userId']),
      shopId: serializer.fromJson<String>(json['shopId']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String>(json['phone']),
      shopName: serializer.fromJson<String>(json['shopName']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'role': serializer.toJson<String>(role),
      'userId': serializer.toJson<String>(userId),
      'shopId': serializer.toJson<String>(shopId),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String>(phone),
      'shopName': serializer.toJson<String>(shopName),
      'deviceId': serializer.toJson<String>(deviceId),
    };
  }

  SessionRow copyWith({
    String? id,
    String? role,
    String? userId,
    String? shopId,
    String? name,
    String? phone,
    String? shopName,
    String? deviceId,
  }) => SessionRow(
    id: id ?? this.id,
    role: role ?? this.role,
    userId: userId ?? this.userId,
    shopId: shopId ?? this.shopId,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    shopName: shopName ?? this.shopName,
    deviceId: deviceId ?? this.deviceId,
  );
  SessionRow copyWithCompanion(SessionCompanion data) {
    return SessionRow(
      id: data.id.present ? data.id.value : this.id,
      role: data.role.present ? data.role.value : this.role,
      userId: data.userId.present ? data.userId.value : this.userId,
      shopId: data.shopId.present ? data.shopId.value : this.shopId,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      shopName: data.shopName.present ? data.shopName.value : this.shopName,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionRow(')
          ..write('id: $id, ')
          ..write('role: $role, ')
          ..write('userId: $userId, ')
          ..write('shopId: $shopId, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('shopName: $shopName, ')
          ..write('deviceId: $deviceId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, role, userId, shopId, name, phone, shopName, deviceId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionRow &&
          other.id == this.id &&
          other.role == this.role &&
          other.userId == this.userId &&
          other.shopId == this.shopId &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.shopName == this.shopName &&
          other.deviceId == this.deviceId);
}

class SessionCompanion extends UpdateCompanion<SessionRow> {
  final Value<String> id;
  final Value<String> role;
  final Value<String> userId;
  final Value<String> shopId;
  final Value<String> name;
  final Value<String> phone;
  final Value<String> shopName;
  final Value<String> deviceId;
  final Value<int> rowid;
  const SessionCompanion({
    this.id = const Value.absent(),
    this.role = const Value.absent(),
    this.userId = const Value.absent(),
    this.shopId = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.shopName = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionCompanion.insert({
    this.id = const Value.absent(),
    required String role,
    required String userId,
    required String shopId,
    required String name,
    this.phone = const Value.absent(),
    required String shopName,
    required String deviceId,
    this.rowid = const Value.absent(),
  }) : role = Value(role),
       userId = Value(userId),
       shopId = Value(shopId),
       name = Value(name),
       shopName = Value(shopName),
       deviceId = Value(deviceId);
  static Insertable<SessionRow> custom({
    Expression<String>? id,
    Expression<String>? role,
    Expression<String>? userId,
    Expression<String>? shopId,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? shopName,
    Expression<String>? deviceId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (role != null) 'role': role,
      if (userId != null) 'user_id': userId,
      if (shopId != null) 'shop_id': shopId,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (shopName != null) 'shop_name': shopName,
      if (deviceId != null) 'device_id': deviceId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionCompanion copyWith({
    Value<String>? id,
    Value<String>? role,
    Value<String>? userId,
    Value<String>? shopId,
    Value<String>? name,
    Value<String>? phone,
    Value<String>? shopName,
    Value<String>? deviceId,
    Value<int>? rowid,
  }) {
    return SessionCompanion(
      id: id ?? this.id,
      role: role ?? this.role,
      userId: userId ?? this.userId,
      shopId: shopId ?? this.shopId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      shopName: shopName ?? this.shopName,
      deviceId: deviceId ?? this.deviceId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (shopId.present) {
      map['shop_id'] = Variable<String>(shopId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (shopName.present) {
      map['shop_name'] = Variable<String>(shopName.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionCompanion(')
          ..write('id: $id, ')
          ..write('role: $role, ')
          ..write('userId: $userId, ')
          ..write('shopId: $shopId, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('shopName: $shopName, ')
          ..write('deviceId: $deviceId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('main'),
  );
  static const VerificationMeta _shopNameMeta = const VerificationMeta(
    'shopName',
  );
  @override
  late final GeneratedColumn<String> shopName = GeneratedColumn<String>(
    'shop_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('আমার দোকান'),
  );
  static const VerificationMeta _shopIdMeta = const VerificationMeta('shopId');
  @override
  late final GeneratedColumn<String> shopId = GeneratedColumn<String>(
    'shop_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ownerNameMeta = const VerificationMeta(
    'ownerName',
  );
  @override
  late final GeneratedColumn<String> ownerName = GeneratedColumn<String>(
    'owner_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _digitsMeta = const VerificationMeta('digits');
  @override
  late final GeneratedColumn<String> digits = GeneratedColumn<String>(
    'digits',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('bn'),
  );
  static const VerificationMeta _themeMeta = const VerificationMeta('theme');
  @override
  late final GeneratedColumn<String> theme = GeneratedColumn<String>(
    'theme',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('light'),
  );
  static const VerificationMeta _langMeta = const VerificationMeta('lang');
  @override
  late final GeneratedColumn<String> lang = GeneratedColumn<String>(
    'lang',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _langPendingMeta = const VerificationMeta(
    'langPending',
  );
  @override
  late final GeneratedColumn<bool> langPending = GeneratedColumn<bool>(
    'lang_pending',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("lang_pending" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _configuredMeta = const VerificationMeta(
    'configured',
  );
  @override
  late final GeneratedColumn<bool> configured = GeneratedColumn<bool>(
    'configured',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("configured" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _cacheJsonMeta = const VerificationMeta(
    'cacheJson',
  );
  @override
  late final GeneratedColumn<String> cacheJson = GeneratedColumn<String>(
    'cache_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _infoJsonMeta = const VerificationMeta(
    'infoJson',
  );
  @override
  late final GeneratedColumn<String> infoJson = GeneratedColumn<String>(
    'info_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    shopName,
    shopId,
    ownerName,
    digits,
    theme,
    lang,
    langPending,
    configured,
    cacheJson,
    infoJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('shop_name')) {
      context.handle(
        _shopNameMeta,
        shopName.isAcceptableOrUnknown(data['shop_name']!, _shopNameMeta),
      );
    }
    if (data.containsKey('shop_id')) {
      context.handle(
        _shopIdMeta,
        shopId.isAcceptableOrUnknown(data['shop_id']!, _shopIdMeta),
      );
    }
    if (data.containsKey('owner_name')) {
      context.handle(
        _ownerNameMeta,
        ownerName.isAcceptableOrUnknown(data['owner_name']!, _ownerNameMeta),
      );
    }
    if (data.containsKey('digits')) {
      context.handle(
        _digitsMeta,
        digits.isAcceptableOrUnknown(data['digits']!, _digitsMeta),
      );
    }
    if (data.containsKey('theme')) {
      context.handle(
        _themeMeta,
        theme.isAcceptableOrUnknown(data['theme']!, _themeMeta),
      );
    }
    if (data.containsKey('lang')) {
      context.handle(
        _langMeta,
        lang.isAcceptableOrUnknown(data['lang']!, _langMeta),
      );
    }
    if (data.containsKey('lang_pending')) {
      context.handle(
        _langPendingMeta,
        langPending.isAcceptableOrUnknown(
          data['lang_pending']!,
          _langPendingMeta,
        ),
      );
    }
    if (data.containsKey('configured')) {
      context.handle(
        _configuredMeta,
        configured.isAcceptableOrUnknown(data['configured']!, _configuredMeta),
      );
    }
    if (data.containsKey('cache_json')) {
      context.handle(
        _cacheJsonMeta,
        cacheJson.isAcceptableOrUnknown(data['cache_json']!, _cacheJsonMeta),
      );
    }
    if (data.containsKey('info_json')) {
      context.handle(
        _infoJsonMeta,
        infoJson.isAcceptableOrUnknown(data['info_json']!, _infoJsonMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      shopName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shop_name'],
      )!,
      shopId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shop_id'],
      ),
      ownerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_name'],
      )!,
      digits: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}digits'],
      )!,
      theme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}theme'],
      )!,
      lang: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lang'],
      ),
      langPending: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}lang_pending'],
      )!,
      configured: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}configured'],
      )!,
      cacheJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cache_json'],
      ),
      infoJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}info_json'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingsRow extends DataClass implements Insertable<SettingsRow> {
  final String id;
  final String shopName;
  final String? shopId;
  final String ownerName;
  final String digits;

  /// থিম on this phone: `light` (default), `dark` or `system` (v4, ADR-0025).
  final String theme;

  /// ভাষা of the logged-in account: `bn`, `bn-en` or `en`; null follows [digits] (v5, ADR-0026).
  final String? lang;

  /// A ভাষা choice not yet sent to the account (v5).
  final bool langPending;
  final bool configured;

  /// The server copy (`LedgerCache`) as JSON, like the web's `settings.main.cache`.
  final String? cacheJson;

  /// The last fetched তথ্য list (`GET /api/info` records) as JSON, for offline (v2).
  final String? infoJson;
  final int updatedAt;
  const SettingsRow({
    required this.id,
    required this.shopName,
    this.shopId,
    required this.ownerName,
    required this.digits,
    required this.theme,
    this.lang,
    required this.langPending,
    required this.configured,
    this.cacheJson,
    this.infoJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['shop_name'] = Variable<String>(shopName);
    if (!nullToAbsent || shopId != null) {
      map['shop_id'] = Variable<String>(shopId);
    }
    map['owner_name'] = Variable<String>(ownerName);
    map['digits'] = Variable<String>(digits);
    map['theme'] = Variable<String>(theme);
    if (!nullToAbsent || lang != null) {
      map['lang'] = Variable<String>(lang);
    }
    map['lang_pending'] = Variable<bool>(langPending);
    map['configured'] = Variable<bool>(configured);
    if (!nullToAbsent || cacheJson != null) {
      map['cache_json'] = Variable<String>(cacheJson);
    }
    if (!nullToAbsent || infoJson != null) {
      map['info_json'] = Variable<String>(infoJson);
    }
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(
      id: Value(id),
      shopName: Value(shopName),
      shopId: shopId == null && nullToAbsent
          ? const Value.absent()
          : Value(shopId),
      ownerName: Value(ownerName),
      digits: Value(digits),
      theme: Value(theme),
      lang: lang == null && nullToAbsent ? const Value.absent() : Value(lang),
      langPending: Value(langPending),
      configured: Value(configured),
      cacheJson: cacheJson == null && nullToAbsent
          ? const Value.absent()
          : Value(cacheJson),
      infoJson: infoJson == null && nullToAbsent
          ? const Value.absent()
          : Value(infoJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory SettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsRow(
      id: serializer.fromJson<String>(json['id']),
      shopName: serializer.fromJson<String>(json['shopName']),
      shopId: serializer.fromJson<String?>(json['shopId']),
      ownerName: serializer.fromJson<String>(json['ownerName']),
      digits: serializer.fromJson<String>(json['digits']),
      theme: serializer.fromJson<String>(json['theme']),
      lang: serializer.fromJson<String?>(json['lang']),
      langPending: serializer.fromJson<bool>(json['langPending']),
      configured: serializer.fromJson<bool>(json['configured']),
      cacheJson: serializer.fromJson<String?>(json['cacheJson']),
      infoJson: serializer.fromJson<String?>(json['infoJson']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'shopName': serializer.toJson<String>(shopName),
      'shopId': serializer.toJson<String?>(shopId),
      'ownerName': serializer.toJson<String>(ownerName),
      'digits': serializer.toJson<String>(digits),
      'theme': serializer.toJson<String>(theme),
      'lang': serializer.toJson<String?>(lang),
      'langPending': serializer.toJson<bool>(langPending),
      'configured': serializer.toJson<bool>(configured),
      'cacheJson': serializer.toJson<String?>(cacheJson),
      'infoJson': serializer.toJson<String?>(infoJson),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  SettingsRow copyWith({
    String? id,
    String? shopName,
    Value<String?> shopId = const Value.absent(),
    String? ownerName,
    String? digits,
    String? theme,
    Value<String?> lang = const Value.absent(),
    bool? langPending,
    bool? configured,
    Value<String?> cacheJson = const Value.absent(),
    Value<String?> infoJson = const Value.absent(),
    int? updatedAt,
  }) => SettingsRow(
    id: id ?? this.id,
    shopName: shopName ?? this.shopName,
    shopId: shopId.present ? shopId.value : this.shopId,
    ownerName: ownerName ?? this.ownerName,
    digits: digits ?? this.digits,
    theme: theme ?? this.theme,
    lang: lang.present ? lang.value : this.lang,
    langPending: langPending ?? this.langPending,
    configured: configured ?? this.configured,
    cacheJson: cacheJson.present ? cacheJson.value : this.cacheJson,
    infoJson: infoJson.present ? infoJson.value : this.infoJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SettingsRow copyWithCompanion(SettingsCompanion data) {
    return SettingsRow(
      id: data.id.present ? data.id.value : this.id,
      shopName: data.shopName.present ? data.shopName.value : this.shopName,
      shopId: data.shopId.present ? data.shopId.value : this.shopId,
      ownerName: data.ownerName.present ? data.ownerName.value : this.ownerName,
      digits: data.digits.present ? data.digits.value : this.digits,
      theme: data.theme.present ? data.theme.value : this.theme,
      lang: data.lang.present ? data.lang.value : this.lang,
      langPending: data.langPending.present
          ? data.langPending.value
          : this.langPending,
      configured: data.configured.present
          ? data.configured.value
          : this.configured,
      cacheJson: data.cacheJson.present ? data.cacheJson.value : this.cacheJson,
      infoJson: data.infoJson.present ? data.infoJson.value : this.infoJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsRow(')
          ..write('id: $id, ')
          ..write('shopName: $shopName, ')
          ..write('shopId: $shopId, ')
          ..write('ownerName: $ownerName, ')
          ..write('digits: $digits, ')
          ..write('theme: $theme, ')
          ..write('lang: $lang, ')
          ..write('langPending: $langPending, ')
          ..write('configured: $configured, ')
          ..write('cacheJson: $cacheJson, ')
          ..write('infoJson: $infoJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    shopName,
    shopId,
    ownerName,
    digits,
    theme,
    lang,
    langPending,
    configured,
    cacheJson,
    infoJson,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsRow &&
          other.id == this.id &&
          other.shopName == this.shopName &&
          other.shopId == this.shopId &&
          other.ownerName == this.ownerName &&
          other.digits == this.digits &&
          other.theme == this.theme &&
          other.lang == this.lang &&
          other.langPending == this.langPending &&
          other.configured == this.configured &&
          other.cacheJson == this.cacheJson &&
          other.infoJson == this.infoJson &&
          other.updatedAt == this.updatedAt);
}

class SettingsCompanion extends UpdateCompanion<SettingsRow> {
  final Value<String> id;
  final Value<String> shopName;
  final Value<String?> shopId;
  final Value<String> ownerName;
  final Value<String> digits;
  final Value<String> theme;
  final Value<String?> lang;
  final Value<bool> langPending;
  final Value<bool> configured;
  final Value<String?> cacheJson;
  final Value<String?> infoJson;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const SettingsCompanion({
    this.id = const Value.absent(),
    this.shopName = const Value.absent(),
    this.shopId = const Value.absent(),
    this.ownerName = const Value.absent(),
    this.digits = const Value.absent(),
    this.theme = const Value.absent(),
    this.lang = const Value.absent(),
    this.langPending = const Value.absent(),
    this.configured = const Value.absent(),
    this.cacheJson = const Value.absent(),
    this.infoJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    this.id = const Value.absent(),
    this.shopName = const Value.absent(),
    this.shopId = const Value.absent(),
    this.ownerName = const Value.absent(),
    this.digits = const Value.absent(),
    this.theme = const Value.absent(),
    this.lang = const Value.absent(),
    this.langPending = const Value.absent(),
    this.configured = const Value.absent(),
    this.cacheJson = const Value.absent(),
    this.infoJson = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : updatedAt = Value(updatedAt);
  static Insertable<SettingsRow> custom({
    Expression<String>? id,
    Expression<String>? shopName,
    Expression<String>? shopId,
    Expression<String>? ownerName,
    Expression<String>? digits,
    Expression<String>? theme,
    Expression<String>? lang,
    Expression<bool>? langPending,
    Expression<bool>? configured,
    Expression<String>? cacheJson,
    Expression<String>? infoJson,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (shopName != null) 'shop_name': shopName,
      if (shopId != null) 'shop_id': shopId,
      if (ownerName != null) 'owner_name': ownerName,
      if (digits != null) 'digits': digits,
      if (theme != null) 'theme': theme,
      if (lang != null) 'lang': lang,
      if (langPending != null) 'lang_pending': langPending,
      if (configured != null) 'configured': configured,
      if (cacheJson != null) 'cache_json': cacheJson,
      if (infoJson != null) 'info_json': infoJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? id,
    Value<String>? shopName,
    Value<String?>? shopId,
    Value<String>? ownerName,
    Value<String>? digits,
    Value<String>? theme,
    Value<String?>? lang,
    Value<bool>? langPending,
    Value<bool>? configured,
    Value<String?>? cacheJson,
    Value<String?>? infoJson,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      id: id ?? this.id,
      shopName: shopName ?? this.shopName,
      shopId: shopId ?? this.shopId,
      ownerName: ownerName ?? this.ownerName,
      digits: digits ?? this.digits,
      theme: theme ?? this.theme,
      lang: lang ?? this.lang,
      langPending: langPending ?? this.langPending,
      configured: configured ?? this.configured,
      cacheJson: cacheJson ?? this.cacheJson,
      infoJson: infoJson ?? this.infoJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (shopName.present) {
      map['shop_name'] = Variable<String>(shopName.value);
    }
    if (shopId.present) {
      map['shop_id'] = Variable<String>(shopId.value);
    }
    if (ownerName.present) {
      map['owner_name'] = Variable<String>(ownerName.value);
    }
    if (digits.present) {
      map['digits'] = Variable<String>(digits.value);
    }
    if (theme.present) {
      map['theme'] = Variable<String>(theme.value);
    }
    if (lang.present) {
      map['lang'] = Variable<String>(lang.value);
    }
    if (langPending.present) {
      map['lang_pending'] = Variable<bool>(langPending.value);
    }
    if (configured.present) {
      map['configured'] = Variable<bool>(configured.value);
    }
    if (cacheJson.present) {
      map['cache_json'] = Variable<String>(cacheJson.value);
    }
    if (infoJson.present) {
      map['info_json'] = Variable<String>(infoJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('id: $id, ')
          ..write('shopName: $shopName, ')
          ..write('shopId: $shopId, ')
          ..write('ownerName: $ownerName, ')
          ..write('digits: $digits, ')
          ..write('theme: $theme, ')
          ..write('lang: $lang, ')
          ..write('langPending: $langPending, ')
          ..write('configured: $configured, ')
          ..write('cacheJson: $cacheJson, ')
          ..write('infoJson: $infoJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TxnInfoTable extends TxnInfo with TableInfo<$TxnInfoTable, TxnInfoRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TxnInfoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _txnIdMeta = const VerificationMeta('txnId');
  @override
  late final GeneratedColumn<String> txnId = GeneratedColumn<String>(
    'txn_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _remarksMeta = const VerificationMeta(
    'remarks',
  );
  @override
  late final GeneratedColumn<String> remarks = GeneratedColumn<String>(
    'remarks',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _writerMeta = const VerificationMeta('writer');
  @override
  late final GeneratedColumn<String> writer = GeneratedColumn<String>(
    'writer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    txnId,
    phone,
    name,
    address,
    remarks,
    createdAt,
    writer,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'txn_info';
  @override
  VerificationContext validateIntegrity(
    Insertable<TxnInfoRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('txn_id')) {
      context.handle(
        _txnIdMeta,
        txnId.isAcceptableOrUnknown(data['txn_id']!, _txnIdMeta),
      );
    } else if (isInserting) {
      context.missing(_txnIdMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    } else if (isInserting) {
      context.missing(_phoneMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('remarks')) {
      context.handle(
        _remarksMeta,
        remarks.isAcceptableOrUnknown(data['remarks']!, _remarksMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('writer')) {
      context.handle(
        _writerMeta,
        writer.isAcceptableOrUnknown(data['writer']!, _writerMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {txnId};
  @override
  TxnInfoRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TxnInfoRow(
      txnId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}txn_id'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      remarks: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remarks'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      writer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}writer'],
      )!,
    );
  }

  @override
  $TxnInfoTable createAlias(String alias) {
    return $TxnInfoTable(attachedDatabase, alias);
  }
}

class TxnInfoRow extends DataClass implements Insertable<TxnInfoRow> {
  final String txnId;
  final String phone;
  final String name;
  final String address;
  final String remarks;
  final int createdAt;
  final String writer;
  const TxnInfoRow({
    required this.txnId,
    required this.phone,
    required this.name,
    required this.address,
    required this.remarks,
    required this.createdAt,
    required this.writer,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['txn_id'] = Variable<String>(txnId);
    map['phone'] = Variable<String>(phone);
    map['name'] = Variable<String>(name);
    map['address'] = Variable<String>(address);
    map['remarks'] = Variable<String>(remarks);
    map['created_at'] = Variable<int>(createdAt);
    map['writer'] = Variable<String>(writer);
    return map;
  }

  TxnInfoCompanion toCompanion(bool nullToAbsent) {
    return TxnInfoCompanion(
      txnId: Value(txnId),
      phone: Value(phone),
      name: Value(name),
      address: Value(address),
      remarks: Value(remarks),
      createdAt: Value(createdAt),
      writer: Value(writer),
    );
  }

  factory TxnInfoRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TxnInfoRow(
      txnId: serializer.fromJson<String>(json['txnId']),
      phone: serializer.fromJson<String>(json['phone']),
      name: serializer.fromJson<String>(json['name']),
      address: serializer.fromJson<String>(json['address']),
      remarks: serializer.fromJson<String>(json['remarks']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      writer: serializer.fromJson<String>(json['writer']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'txnId': serializer.toJson<String>(txnId),
      'phone': serializer.toJson<String>(phone),
      'name': serializer.toJson<String>(name),
      'address': serializer.toJson<String>(address),
      'remarks': serializer.toJson<String>(remarks),
      'createdAt': serializer.toJson<int>(createdAt),
      'writer': serializer.toJson<String>(writer),
    };
  }

  TxnInfoRow copyWith({
    String? txnId,
    String? phone,
    String? name,
    String? address,
    String? remarks,
    int? createdAt,
    String? writer,
  }) => TxnInfoRow(
    txnId: txnId ?? this.txnId,
    phone: phone ?? this.phone,
    name: name ?? this.name,
    address: address ?? this.address,
    remarks: remarks ?? this.remarks,
    createdAt: createdAt ?? this.createdAt,
    writer: writer ?? this.writer,
  );
  TxnInfoRow copyWithCompanion(TxnInfoCompanion data) {
    return TxnInfoRow(
      txnId: data.txnId.present ? data.txnId.value : this.txnId,
      phone: data.phone.present ? data.phone.value : this.phone,
      name: data.name.present ? data.name.value : this.name,
      address: data.address.present ? data.address.value : this.address,
      remarks: data.remarks.present ? data.remarks.value : this.remarks,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      writer: data.writer.present ? data.writer.value : this.writer,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TxnInfoRow(')
          ..write('txnId: $txnId, ')
          ..write('phone: $phone, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('remarks: $remarks, ')
          ..write('createdAt: $createdAt, ')
          ..write('writer: $writer')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(txnId, phone, name, address, remarks, createdAt, writer);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TxnInfoRow &&
          other.txnId == this.txnId &&
          other.phone == this.phone &&
          other.name == this.name &&
          other.address == this.address &&
          other.remarks == this.remarks &&
          other.createdAt == this.createdAt &&
          other.writer == this.writer);
}

class TxnInfoCompanion extends UpdateCompanion<TxnInfoRow> {
  final Value<String> txnId;
  final Value<String> phone;
  final Value<String> name;
  final Value<String> address;
  final Value<String> remarks;
  final Value<int> createdAt;
  final Value<String> writer;
  final Value<int> rowid;
  const TxnInfoCompanion({
    this.txnId = const Value.absent(),
    this.phone = const Value.absent(),
    this.name = const Value.absent(),
    this.address = const Value.absent(),
    this.remarks = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.writer = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TxnInfoCompanion.insert({
    required String txnId,
    required String phone,
    required String name,
    this.address = const Value.absent(),
    this.remarks = const Value.absent(),
    required int createdAt,
    this.writer = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : txnId = Value(txnId),
       phone = Value(phone),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<TxnInfoRow> custom({
    Expression<String>? txnId,
    Expression<String>? phone,
    Expression<String>? name,
    Expression<String>? address,
    Expression<String>? remarks,
    Expression<int>? createdAt,
    Expression<String>? writer,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (txnId != null) 'txn_id': txnId,
      if (phone != null) 'phone': phone,
      if (name != null) 'name': name,
      if (address != null) 'address': address,
      if (remarks != null) 'remarks': remarks,
      if (createdAt != null) 'created_at': createdAt,
      if (writer != null) 'writer': writer,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TxnInfoCompanion copyWith({
    Value<String>? txnId,
    Value<String>? phone,
    Value<String>? name,
    Value<String>? address,
    Value<String>? remarks,
    Value<int>? createdAt,
    Value<String>? writer,
    Value<int>? rowid,
  }) {
    return TxnInfoCompanion(
      txnId: txnId ?? this.txnId,
      phone: phone ?? this.phone,
      name: name ?? this.name,
      address: address ?? this.address,
      remarks: remarks ?? this.remarks,
      createdAt: createdAt ?? this.createdAt,
      writer: writer ?? this.writer,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (txnId.present) {
      map['txn_id'] = Variable<String>(txnId.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (remarks.present) {
      map['remarks'] = Variable<String>(remarks.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (writer.present) {
      map['writer'] = Variable<String>(writer.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TxnInfoCompanion(')
          ..write('txnId: $txnId, ')
          ..write('phone: $phone, ')
          ..write('name: $name, ')
          ..write('address: $address, ')
          ..write('remarks: $remarks, ')
          ..write('createdAt: $createdAt, ')
          ..write('writer: $writer, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PhotosTable extends Photos with TableInfo<$PhotosTable, PhotoRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  static const VerificationMeta _contentTypeMeta = const VerificationMeta(
    'contentType',
  );
  @override
  late final GeneratedColumn<String> contentType = GeneratedColumn<String>(
    'content_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<Uint8List> bytes = GeneratedColumn<Uint8List>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    phone,
    kind,
    contentType,
    bytes,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<PhotoRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    } else if (isInserting) {
      context.missing(_phoneMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('content_type')) {
      context.handle(
        _contentTypeMeta,
        contentType.isAcceptableOrUnknown(
          data['content_type']!,
          _contentTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentTypeMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    } else if (isInserting) {
      context.missing(_bytesMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PhotoRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PhotoRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      contentType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_type'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}bytes'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PhotosTable createAlias(String alias) {
    return $PhotosTable(attachedDatabase, alias);
  }
}

class PhotoRow extends DataClass implements Insertable<PhotoRow> {
  final String id;
  final String phone;
  final String kind;
  final String contentType;
  final Uint8List bytes;
  final int createdAt;
  const PhotoRow({
    required this.id,
    required this.phone,
    required this.kind,
    required this.contentType,
    required this.bytes,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['phone'] = Variable<String>(phone);
    map['kind'] = Variable<String>(kind);
    map['content_type'] = Variable<String>(contentType);
    map['bytes'] = Variable<Uint8List>(bytes);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  PhotosCompanion toCompanion(bool nullToAbsent) {
    return PhotosCompanion(
      id: Value(id),
      phone: Value(phone),
      kind: Value(kind),
      contentType: Value(contentType),
      bytes: Value(bytes),
      createdAt: Value(createdAt),
    );
  }

  factory PhotoRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PhotoRow(
      id: serializer.fromJson<String>(json['id']),
      phone: serializer.fromJson<String>(json['phone']),
      kind: serializer.fromJson<String>(json['kind']),
      contentType: serializer.fromJson<String>(json['contentType']),
      bytes: serializer.fromJson<Uint8List>(json['bytes']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'phone': serializer.toJson<String>(phone),
      'kind': serializer.toJson<String>(kind),
      'contentType': serializer.toJson<String>(contentType),
      'bytes': serializer.toJson<Uint8List>(bytes),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  PhotoRow copyWith({
    String? id,
    String? phone,
    String? kind,
    String? contentType,
    Uint8List? bytes,
    int? createdAt,
  }) => PhotoRow(
    id: id ?? this.id,
    phone: phone ?? this.phone,
    kind: kind ?? this.kind,
    contentType: contentType ?? this.contentType,
    bytes: bytes ?? this.bytes,
    createdAt: createdAt ?? this.createdAt,
  );
  PhotoRow copyWithCompanion(PhotosCompanion data) {
    return PhotoRow(
      id: data.id.present ? data.id.value : this.id,
      phone: data.phone.present ? data.phone.value : this.phone,
      kind: data.kind.present ? data.kind.value : this.kind,
      contentType: data.contentType.present
          ? data.contentType.value
          : this.contentType,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PhotoRow(')
          ..write('id: $id, ')
          ..write('phone: $phone, ')
          ..write('kind: $kind, ')
          ..write('contentType: $contentType, ')
          ..write('bytes: $bytes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    phone,
    kind,
    contentType,
    $driftBlobEquality.hash(bytes),
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PhotoRow &&
          other.id == this.id &&
          other.phone == this.phone &&
          other.kind == this.kind &&
          other.contentType == this.contentType &&
          $driftBlobEquality.equals(other.bytes, this.bytes) &&
          other.createdAt == this.createdAt);
}

class PhotosCompanion extends UpdateCompanion<PhotoRow> {
  final Value<String> id;
  final Value<String> phone;
  final Value<String> kind;
  final Value<String> contentType;
  final Value<Uint8List> bytes;
  final Value<int> createdAt;
  final Value<int> rowid;
  const PhotosCompanion({
    this.id = const Value.absent(),
    this.phone = const Value.absent(),
    this.kind = const Value.absent(),
    this.contentType = const Value.absent(),
    this.bytes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PhotosCompanion.insert({
    required String id,
    required String phone,
    required String kind,
    required String contentType,
    required Uint8List bytes,
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       phone = Value(phone),
       kind = Value(kind),
       contentType = Value(contentType),
       bytes = Value(bytes),
       createdAt = Value(createdAt);
  static Insertable<PhotoRow> custom({
    Expression<String>? id,
    Expression<String>? phone,
    Expression<String>? kind,
    Expression<String>? contentType,
    Expression<Uint8List>? bytes,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (phone != null) 'phone': phone,
      if (kind != null) 'kind': kind,
      if (contentType != null) 'content_type': contentType,
      if (bytes != null) 'bytes': bytes,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PhotosCompanion copyWith({
    Value<String>? id,
    Value<String>? phone,
    Value<String>? kind,
    Value<String>? contentType,
    Value<Uint8List>? bytes,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return PhotosCompanion(
      id: id ?? this.id,
      phone: phone ?? this.phone,
      kind: kind ?? this.kind,
      contentType: contentType ?? this.contentType,
      bytes: bytes ?? this.bytes,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (contentType.present) {
      map['content_type'] = Variable<String>(contentType.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<Uint8List>(bytes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PhotosCompanion(')
          ..write('id: $id, ')
          ..write('phone: $phone, ')
          ..write('kind: $kind, ')
          ..write('contentType: $contentType, ')
          ..write('bytes: $bytes, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $TransactionsTable transactions = $TransactionsTable(this);
  late final $TxnLegsTable txnLegs = $TxnLegsTable(this);
  late final $PeopleTable people = $PeopleTable(this);
  late final $LoansTable loans = $LoansTable(this);
  late final $LoanEventsTable loanEvents = $LoanEventsTable(this);
  late final $SessionTable session = $SessionTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $TxnInfoTable txnInfo = $TxnInfoTable(this);
  late final $PhotosTable photos = $PhotosTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    transactions,
    txnLegs,
    people,
    loans,
    loanEvents,
    session,
    settings,
    txnInfo,
    photos,
  ];
}

typedef $$TransactionsTableCreateCompanionBuilder =
    TransactionsCompanion Function({
      required String id,
      required String txnType,
      required int amountPaisa,
      required String date,
      Value<String> status,
      required int createdAt,
      required int updatedAt,
      required String deviceId,
      Value<bool> synced,
      Value<int> version,
      Value<bool> deleted,
      Value<String?> voidReason,
      Value<String> phone,
      Value<String> party,
      Value<String> writer,
      Value<String?> loanId,
      Value<String?> loanEventId,
      Value<int> rowid,
    });
typedef $$TransactionsTableUpdateCompanionBuilder =
    TransactionsCompanion Function({
      Value<String> id,
      Value<String> txnType,
      Value<int> amountPaisa,
      Value<String> date,
      Value<String> status,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<String> deviceId,
      Value<bool> synced,
      Value<int> version,
      Value<bool> deleted,
      Value<String?> voidReason,
      Value<String> phone,
      Value<String> party,
      Value<String> writer,
      Value<String?> loanId,
      Value<String?> loanEventId,
      Value<int> rowid,
    });

class $$TransactionsTableFilterComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableFilterComposer({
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

  ColumnFilters<String> get txnType => $composableBuilder(
    column: $table.txnType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaisa => $composableBuilder(
    column: $table.amountPaisa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get synced => $composableBuilder(
    column: $table.synced,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get voidReason => $composableBuilder(
    column: $table.voidReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get party => $composableBuilder(
    column: $table.party,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get writer => $composableBuilder(
    column: $table.writer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get loanId => $composableBuilder(
    column: $table.loanId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get loanEventId => $composableBuilder(
    column: $table.loanEventId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TransactionsTableOrderingComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableOrderingComposer({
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

  ColumnOrderings<String> get txnType => $composableBuilder(
    column: $table.txnType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaisa => $composableBuilder(
    column: $table.amountPaisa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get synced => $composableBuilder(
    column: $table.synced,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get deleted => $composableBuilder(
    column: $table.deleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get voidReason => $composableBuilder(
    column: $table.voidReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get party => $composableBuilder(
    column: $table.party,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get writer => $composableBuilder(
    column: $table.writer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get loanId => $composableBuilder(
    column: $table.loanId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get loanEventId => $composableBuilder(
    column: $table.loanEventId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TransactionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TransactionsTable> {
  $$TransactionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get txnType =>
      $composableBuilder(column: $table.txnType, builder: (column) => column);

  GeneratedColumn<int> get amountPaisa => $composableBuilder(
    column: $table.amountPaisa,
    builder: (column) => column,
  );

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<bool> get synced =>
      $composableBuilder(column: $table.synced, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);

  GeneratedColumn<String> get voidReason => $composableBuilder(
    column: $table.voidReason,
    builder: (column) => column,
  );

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get party =>
      $composableBuilder(column: $table.party, builder: (column) => column);

  GeneratedColumn<String> get writer =>
      $composableBuilder(column: $table.writer, builder: (column) => column);

  GeneratedColumn<String> get loanId =>
      $composableBuilder(column: $table.loanId, builder: (column) => column);

  GeneratedColumn<String> get loanEventId => $composableBuilder(
    column: $table.loanEventId,
    builder: (column) => column,
  );
}

class $$TransactionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransactionsTable,
          TxnRow,
          $$TransactionsTableFilterComposer,
          $$TransactionsTableOrderingComposer,
          $$TransactionsTableAnnotationComposer,
          $$TransactionsTableCreateCompanionBuilder,
          $$TransactionsTableUpdateCompanionBuilder,
          (TxnRow, BaseReferences<_$AppDatabase, $TransactionsTable, TxnRow>),
          TxnRow,
          PrefetchHooks Function()
        > {
  $$TransactionsTableTableManager(_$AppDatabase db, $TransactionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TransactionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TransactionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransactionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> txnType = const Value.absent(),
                Value<int> amountPaisa = const Value.absent(),
                Value<String> date = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<bool> synced = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String?> voidReason = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> party = const Value.absent(),
                Value<String> writer = const Value.absent(),
                Value<String?> loanId = const Value.absent(),
                Value<String?> loanEventId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion(
                id: id,
                txnType: txnType,
                amountPaisa: amountPaisa,
                date: date,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deviceId: deviceId,
                synced: synced,
                version: version,
                deleted: deleted,
                voidReason: voidReason,
                phone: phone,
                party: party,
                writer: writer,
                loanId: loanId,
                loanEventId: loanEventId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String txnType,
                required int amountPaisa,
                required String date,
                Value<String> status = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                required String deviceId,
                Value<bool> synced = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<String?> voidReason = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> party = const Value.absent(),
                Value<String> writer = const Value.absent(),
                Value<String?> loanId = const Value.absent(),
                Value<String?> loanEventId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransactionsCompanion.insert(
                id: id,
                txnType: txnType,
                amountPaisa: amountPaisa,
                date: date,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deviceId: deviceId,
                synced: synced,
                version: version,
                deleted: deleted,
                voidReason: voidReason,
                phone: phone,
                party: party,
                writer: writer,
                loanId: loanId,
                loanEventId: loanEventId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransactionsTable, TxnRow>(table),
                  BaseReferences<_$AppDatabase, $TransactionsTable, TxnRow>(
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

typedef $$TransactionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransactionsTable,
      TxnRow,
      $$TransactionsTableFilterComposer,
      $$TransactionsTableOrderingComposer,
      $$TransactionsTableAnnotationComposer,
      $$TransactionsTableCreateCompanionBuilder,
      $$TransactionsTableUpdateCompanionBuilder,
      (TxnRow, BaseReferences<_$AppDatabase, $TransactionsTable, TxnRow>),
      TxnRow,
      PrefetchHooks Function()
    >;
typedef $$TxnLegsTableCreateCompanionBuilder = TxnLegsCompanion Function({
  required String id,
  required String txnId,
  required String pocketId,
  required int amountPaisa,
  Value<int> rowid,
});
typedef $$TxnLegsTableUpdateCompanionBuilder = TxnLegsCompanion Function({
  Value<String> id,
  Value<String> txnId,
  Value<String> pocketId,
  Value<int> amountPaisa,
  Value<int> rowid,
});

class $$TxnLegsTableFilterComposer
    extends Composer<_$AppDatabase, $TxnLegsTable> {
  $$TxnLegsTableFilterComposer({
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

  ColumnFilters<String> get txnId => $composableBuilder(
    column: $table.txnId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pocketId => $composableBuilder(
    column: $table.pocketId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaisa => $composableBuilder(
    column: $table.amountPaisa,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TxnLegsTableOrderingComposer
    extends Composer<_$AppDatabase, $TxnLegsTable> {
  $$TxnLegsTableOrderingComposer({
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

  ColumnOrderings<String> get txnId => $composableBuilder(
    column: $table.txnId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pocketId => $composableBuilder(
    column: $table.pocketId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaisa => $composableBuilder(
    column: $table.amountPaisa,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TxnLegsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TxnLegsTable> {
  $$TxnLegsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get txnId =>
      $composableBuilder(column: $table.txnId, builder: (column) => column);

  GeneratedColumn<String> get pocketId =>
      $composableBuilder(column: $table.pocketId, builder: (column) => column);

  GeneratedColumn<int> get amountPaisa => $composableBuilder(
    column: $table.amountPaisa,
    builder: (column) => column,
  );
}

class $$TxnLegsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TxnLegsTable,
          LegRow,
          $$TxnLegsTableFilterComposer,
          $$TxnLegsTableOrderingComposer,
          $$TxnLegsTableAnnotationComposer,
          $$TxnLegsTableCreateCompanionBuilder,
          $$TxnLegsTableUpdateCompanionBuilder,
          (LegRow, BaseReferences<_$AppDatabase, $TxnLegsTable, LegRow>),
          LegRow,
          PrefetchHooks Function()
        > {
  $$TxnLegsTableTableManager(_$AppDatabase db, $TxnLegsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TxnLegsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TxnLegsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TxnLegsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> txnId = const Value.absent(),
                Value<String> pocketId = const Value.absent(),
                Value<int> amountPaisa = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TxnLegsCompanion(
                id: id,
                txnId: txnId,
                pocketId: pocketId,
                amountPaisa: amountPaisa,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String txnId,
                required String pocketId,
                required int amountPaisa,
                Value<int> rowid = const Value.absent(),
              }) => TxnLegsCompanion.insert(
                id: id,
                txnId: txnId,
                pocketId: pocketId,
                amountPaisa: amountPaisa,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TxnLegsTable, LegRow>(table),
                  BaseReferences<_$AppDatabase, $TxnLegsTable, LegRow>(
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

typedef $$TxnLegsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TxnLegsTable,
      LegRow,
      $$TxnLegsTableFilterComposer,
      $$TxnLegsTableOrderingComposer,
      $$TxnLegsTableAnnotationComposer,
      $$TxnLegsTableCreateCompanionBuilder,
      $$TxnLegsTableUpdateCompanionBuilder,
      (LegRow, BaseReferences<_$AppDatabase, $TxnLegsTable, LegRow>),
      LegRow,
      PrefetchHooks Function()
    >;
typedef $$PeopleTableCreateCompanionBuilder = PeopleCompanion Function({
  required String id,
  required String name,
  Value<String> phone,
  Value<String> writer,
  required int createdAt,
  Value<bool> synced,
  Value<int> rowid,
});
typedef $$PeopleTableUpdateCompanionBuilder = PeopleCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> phone,
  Value<String> writer,
  Value<int> createdAt,
  Value<bool> synced,
  Value<int> rowid,
});

class $$PeopleTableFilterComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get writer => $composableBuilder(
    column: $table.writer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get synced => $composableBuilder(
    column: $table.synced,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PeopleTableOrderingComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get writer => $composableBuilder(
    column: $table.writer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get synced => $composableBuilder(
    column: $table.synced,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PeopleTableAnnotationComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get writer =>
      $composableBuilder(column: $table.writer, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get synced =>
      $composableBuilder(column: $table.synced, builder: (column) => column);
}

class $$PeopleTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PeopleTable,
          PersonRow,
          $$PeopleTableFilterComposer,
          $$PeopleTableOrderingComposer,
          $$PeopleTableAnnotationComposer,
          $$PeopleTableCreateCompanionBuilder,
          $$PeopleTableUpdateCompanionBuilder,
          (PersonRow, BaseReferences<_$AppDatabase, $PeopleTable, PersonRow>),
          PersonRow,
          PrefetchHooks Function()
        > {
  $$PeopleTableTableManager(_$AppDatabase db, $PeopleTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PeopleTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PeopleTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PeopleTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> writer = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<bool> synced = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeopleCompanion(
                id: id,
                name: name,
                phone: phone,
                writer: writer,
                createdAt: createdAt,
                synced: synced,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String> phone = const Value.absent(),
                Value<String> writer = const Value.absent(),
                required int createdAt,
                Value<bool> synced = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeopleCompanion.insert(
                id: id,
                name: name,
                phone: phone,
                writer: writer,
                createdAt: createdAt,
                synced: synced,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PeopleTable, PersonRow>(table),
                  BaseReferences<_$AppDatabase, $PeopleTable, PersonRow>(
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

typedef $$PeopleTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PeopleTable,
      PersonRow,
      $$PeopleTableFilterComposer,
      $$PeopleTableOrderingComposer,
      $$PeopleTableAnnotationComposer,
      $$PeopleTableCreateCompanionBuilder,
      $$PeopleTableUpdateCompanionBuilder,
      (PersonRow, BaseReferences<_$AppDatabase, $PeopleTable, PersonRow>),
      PersonRow,
      PrefetchHooks Function()
    >;
typedef $$LoansTableCreateCompanionBuilder = LoansCompanion Function({
  required String id,
  required String personId,
  required String direction,
  required int principalPaisa,
  required String pocketId,
  required int openedAt,
  Value<int?> dueAt,
  Value<String> status,
  Value<bool> synced,
  Value<String> writer,
  Value<int> rowid,
});
typedef $$LoansTableUpdateCompanionBuilder = LoansCompanion Function({
  Value<String> id,
  Value<String> personId,
  Value<String> direction,
  Value<int> principalPaisa,
  Value<String> pocketId,
  Value<int> openedAt,
  Value<int?> dueAt,
  Value<String> status,
  Value<bool> synced,
  Value<String> writer,
  Value<int> rowid,
});

class $$LoansTableFilterComposer extends Composer<_$AppDatabase, $LoansTable> {
  $$LoansTableFilterComposer({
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

  ColumnFilters<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get principalPaisa => $composableBuilder(
    column: $table.principalPaisa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pocketId => $composableBuilder(
    column: $table.pocketId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get synced => $composableBuilder(
    column: $table.synced,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get writer => $composableBuilder(
    column: $table.writer,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LoansTableOrderingComposer
    extends Composer<_$AppDatabase, $LoansTable> {
  $$LoansTableOrderingComposer({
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

  ColumnOrderings<String> get personId => $composableBuilder(
    column: $table.personId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get principalPaisa => $composableBuilder(
    column: $table.principalPaisa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pocketId => $composableBuilder(
    column: $table.pocketId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get synced => $composableBuilder(
    column: $table.synced,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get writer => $composableBuilder(
    column: $table.writer,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LoansTableAnnotationComposer
    extends Composer<_$AppDatabase, $LoansTable> {
  $$LoansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get personId =>
      $composableBuilder(column: $table.personId, builder: (column) => column);

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<int> get principalPaisa => $composableBuilder(
    column: $table.principalPaisa,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pocketId =>
      $composableBuilder(column: $table.pocketId, builder: (column) => column);

  GeneratedColumn<int> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);

  GeneratedColumn<int> get dueAt =>
      $composableBuilder(column: $table.dueAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get synced =>
      $composableBuilder(column: $table.synced, builder: (column) => column);

  GeneratedColumn<String> get writer =>
      $composableBuilder(column: $table.writer, builder: (column) => column);
}

class $$LoansTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LoansTable,
          LoanRow,
          $$LoansTableFilterComposer,
          $$LoansTableOrderingComposer,
          $$LoansTableAnnotationComposer,
          $$LoansTableCreateCompanionBuilder,
          $$LoansTableUpdateCompanionBuilder,
          (LoanRow, BaseReferences<_$AppDatabase, $LoansTable, LoanRow>),
          LoanRow,
          PrefetchHooks Function()
        > {
  $$LoansTableTableManager(_$AppDatabase db, $LoansTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LoansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LoansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LoansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> personId = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<int> principalPaisa = const Value.absent(),
                Value<String> pocketId = const Value.absent(),
                Value<int> openedAt = const Value.absent(),
                Value<int?> dueAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> synced = const Value.absent(),
                Value<String> writer = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LoansCompanion(
                id: id,
                personId: personId,
                direction: direction,
                principalPaisa: principalPaisa,
                pocketId: pocketId,
                openedAt: openedAt,
                dueAt: dueAt,
                status: status,
                synced: synced,
                writer: writer,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String personId,
                required String direction,
                required int principalPaisa,
                required String pocketId,
                required int openedAt,
                Value<int?> dueAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> synced = const Value.absent(),
                Value<String> writer = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LoansCompanion.insert(
                id: id,
                personId: personId,
                direction: direction,
                principalPaisa: principalPaisa,
                pocketId: pocketId,
                openedAt: openedAt,
                dueAt: dueAt,
                status: status,
                synced: synced,
                writer: writer,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LoansTable, LoanRow>(table),
                  BaseReferences<_$AppDatabase, $LoansTable, LoanRow>(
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

typedef $$LoansTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LoansTable,
      LoanRow,
      $$LoansTableFilterComposer,
      $$LoansTableOrderingComposer,
      $$LoansTableAnnotationComposer,
      $$LoansTableCreateCompanionBuilder,
      $$LoansTableUpdateCompanionBuilder,
      (LoanRow, BaseReferences<_$AppDatabase, $LoansTable, LoanRow>),
      LoanRow,
      PrefetchHooks Function()
    >;
typedef $$LoanEventsTableCreateCompanionBuilder = LoanEventsCompanion Function({
  required String id,
  required String loanId,
  required String type,
  required int amountPaisa,
  required int at,
  Value<String?> note,
  Value<bool> synced,
  Value<String> writer,
  Value<int> rowid,
});
typedef $$LoanEventsTableUpdateCompanionBuilder = LoanEventsCompanion Function({
  Value<String> id,
  Value<String> loanId,
  Value<String> type,
  Value<int> amountPaisa,
  Value<int> at,
  Value<String?> note,
  Value<bool> synced,
  Value<String> writer,
  Value<int> rowid,
});

class $$LoanEventsTableFilterComposer
    extends Composer<_$AppDatabase, $LoanEventsTable> {
  $$LoanEventsTableFilterComposer({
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

  ColumnFilters<String> get loanId => $composableBuilder(
    column: $table.loanId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amountPaisa => $composableBuilder(
    column: $table.amountPaisa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get synced => $composableBuilder(
    column: $table.synced,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get writer => $composableBuilder(
    column: $table.writer,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LoanEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $LoanEventsTable> {
  $$LoanEventsTableOrderingComposer({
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

  ColumnOrderings<String> get loanId => $composableBuilder(
    column: $table.loanId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amountPaisa => $composableBuilder(
    column: $table.amountPaisa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get synced => $composableBuilder(
    column: $table.synced,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get writer => $composableBuilder(
    column: $table.writer,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LoanEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LoanEventsTable> {
  $$LoanEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get loanId =>
      $composableBuilder(column: $table.loanId, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get amountPaisa => $composableBuilder(
    column: $table.amountPaisa,
    builder: (column) => column,
  );

  GeneratedColumn<int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<bool> get synced =>
      $composableBuilder(column: $table.synced, builder: (column) => column);

  GeneratedColumn<String> get writer =>
      $composableBuilder(column: $table.writer, builder: (column) => column);
}

class $$LoanEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LoanEventsTable,
          LoanEventRow,
          $$LoanEventsTableFilterComposer,
          $$LoanEventsTableOrderingComposer,
          $$LoanEventsTableAnnotationComposer,
          $$LoanEventsTableCreateCompanionBuilder,
          $$LoanEventsTableUpdateCompanionBuilder,
          (
            LoanEventRow,
            BaseReferences<_$AppDatabase, $LoanEventsTable, LoanEventRow>,
          ),
          LoanEventRow,
          PrefetchHooks Function()
        > {
  $$LoanEventsTableTableManager(_$AppDatabase db, $LoanEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LoanEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LoanEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LoanEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> loanId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<int> amountPaisa = const Value.absent(),
                Value<int> at = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<bool> synced = const Value.absent(),
                Value<String> writer = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LoanEventsCompanion(
                id: id,
                loanId: loanId,
                type: type,
                amountPaisa: amountPaisa,
                at: at,
                note: note,
                synced: synced,
                writer: writer,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String loanId,
                required String type,
                required int amountPaisa,
                required int at,
                Value<String?> note = const Value.absent(),
                Value<bool> synced = const Value.absent(),
                Value<String> writer = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LoanEventsCompanion.insert(
                id: id,
                loanId: loanId,
                type: type,
                amountPaisa: amountPaisa,
                at: at,
                note: note,
                synced: synced,
                writer: writer,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LoanEventsTable, LoanEventRow>(table),
                  BaseReferences<_$AppDatabase, $LoanEventsTable, LoanEventRow>(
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

typedef $$LoanEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LoanEventsTable,
      LoanEventRow,
      $$LoanEventsTableFilterComposer,
      $$LoanEventsTableOrderingComposer,
      $$LoanEventsTableAnnotationComposer,
      $$LoanEventsTableCreateCompanionBuilder,
      $$LoanEventsTableUpdateCompanionBuilder,
      (
        LoanEventRow,
        BaseReferences<_$AppDatabase, $LoanEventsTable, LoanEventRow>,
      ),
      LoanEventRow,
      PrefetchHooks Function()
    >;
typedef $$SessionTableCreateCompanionBuilder = SessionCompanion Function({
  Value<String> id,
  required String role,
  required String userId,
  required String shopId,
  required String name,
  Value<String> phone,
  required String shopName,
  required String deviceId,
  Value<int> rowid,
});
typedef $$SessionTableUpdateCompanionBuilder = SessionCompanion Function({
  Value<String> id,
  Value<String> role,
  Value<String> userId,
  Value<String> shopId,
  Value<String> name,
  Value<String> phone,
  Value<String> shopName,
  Value<String> deviceId,
  Value<int> rowid,
});

class $$SessionTableFilterComposer
    extends Composer<_$AppDatabase, $SessionTable> {
  $$SessionTableFilterComposer({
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

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shopId => $composableBuilder(
    column: $table.shopId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shopName => $composableBuilder(
    column: $table.shopName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SessionTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionTable> {
  $$SessionTableOrderingComposer({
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

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shopId => $composableBuilder(
    column: $table.shopId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shopName => $composableBuilder(
    column: $table.shopName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SessionTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionTable> {
  $$SessionTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get shopId =>
      $composableBuilder(column: $table.shopId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get shopName =>
      $composableBuilder(column: $table.shopName, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);
}

class $$SessionTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionTable,
          SessionRow,
          $$SessionTableFilterComposer,
          $$SessionTableOrderingComposer,
          $$SessionTableAnnotationComposer,
          $$SessionTableCreateCompanionBuilder,
          $$SessionTableUpdateCompanionBuilder,
          (
            SessionRow,
            BaseReferences<_$AppDatabase, $SessionTable, SessionRow>,
          ),
          SessionRow,
          PrefetchHooks Function()
        > {
  $$SessionTableTableManager(_$AppDatabase db, $SessionTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> shopId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> shopName = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionCompanion(
                id: id,
                role: role,
                userId: userId,
                shopId: shopId,
                name: name,
                phone: phone,
                shopName: shopName,
                deviceId: deviceId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                required String role,
                required String userId,
                required String shopId,
                required String name,
                Value<String> phone = const Value.absent(),
                required String shopName,
                required String deviceId,
                Value<int> rowid = const Value.absent(),
              }) => SessionCompanion.insert(
                id: id,
                role: role,
                userId: userId,
                shopId: shopId,
                name: name,
                phone: phone,
                shopName: shopName,
                deviceId: deviceId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionTable, SessionRow>(table),
                  BaseReferences<_$AppDatabase, $SessionTable, SessionRow>(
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

typedef $$SessionTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionTable,
      SessionRow,
      $$SessionTableFilterComposer,
      $$SessionTableOrderingComposer,
      $$SessionTableAnnotationComposer,
      $$SessionTableCreateCompanionBuilder,
      $$SessionTableUpdateCompanionBuilder,
      (SessionRow, BaseReferences<_$AppDatabase, $SessionTable, SessionRow>),
      SessionRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  Value<String> id,
  Value<String> shopName,
  Value<String?> shopId,
  Value<String> ownerName,
  Value<String> digits,
  Value<String> theme,
  Value<String?> lang,
  Value<bool> langPending,
  Value<bool> configured,
  Value<String?> cacheJson,
  Value<String?> infoJson,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> id,
  Value<String> shopName,
  Value<String?> shopId,
  Value<String> ownerName,
  Value<String> digits,
  Value<String> theme,
  Value<String?> lang,
  Value<bool> langPending,
  Value<bool> configured,
  Value<String?> cacheJson,
  Value<String?> infoJson,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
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

  ColumnFilters<String> get shopName => $composableBuilder(
    column: $table.shopName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shopId => $composableBuilder(
    column: $table.shopId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerName => $composableBuilder(
    column: $table.ownerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get digits => $composableBuilder(
    column: $table.digits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get theme => $composableBuilder(
    column: $table.theme,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lang => $composableBuilder(
    column: $table.lang,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get langPending => $composableBuilder(
    column: $table.langPending,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get configured => $composableBuilder(
    column: $table.configured,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cacheJson => $composableBuilder(
    column: $table.cacheJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get infoJson => $composableBuilder(
    column: $table.infoJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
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

  ColumnOrderings<String> get shopName => $composableBuilder(
    column: $table.shopName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shopId => $composableBuilder(
    column: $table.shopId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerName => $composableBuilder(
    column: $table.ownerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get digits => $composableBuilder(
    column: $table.digits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get theme => $composableBuilder(
    column: $table.theme,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lang => $composableBuilder(
    column: $table.lang,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get langPending => $composableBuilder(
    column: $table.langPending,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get configured => $composableBuilder(
    column: $table.configured,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cacheJson => $composableBuilder(
    column: $table.cacheJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get infoJson => $composableBuilder(
    column: $table.infoJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get shopName =>
      $composableBuilder(column: $table.shopName, builder: (column) => column);

  GeneratedColumn<String> get shopId =>
      $composableBuilder(column: $table.shopId, builder: (column) => column);

  GeneratedColumn<String> get ownerName =>
      $composableBuilder(column: $table.ownerName, builder: (column) => column);

  GeneratedColumn<String> get digits =>
      $composableBuilder(column: $table.digits, builder: (column) => column);

  GeneratedColumn<String> get theme =>
      $composableBuilder(column: $table.theme, builder: (column) => column);

  GeneratedColumn<String> get lang =>
      $composableBuilder(column: $table.lang, builder: (column) => column);

  GeneratedColumn<bool> get langPending => $composableBuilder(
    column: $table.langPending,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get configured => $composableBuilder(
    column: $table.configured,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cacheJson =>
      $composableBuilder(column: $table.cacheJson, builder: (column) => column);

  GeneratedColumn<String> get infoJson =>
      $composableBuilder(column: $table.infoJson, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingsRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingsRow,
            BaseReferences<_$AppDatabase, $SettingsTable, SettingsRow>,
          ),
          SettingsRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> shopName = const Value.absent(),
                Value<String?> shopId = const Value.absent(),
                Value<String> ownerName = const Value.absent(),
                Value<String> digits = const Value.absent(),
                Value<String> theme = const Value.absent(),
                Value<String?> lang = const Value.absent(),
                Value<bool> langPending = const Value.absent(),
                Value<bool> configured = const Value.absent(),
                Value<String?> cacheJson = const Value.absent(),
                Value<String?> infoJson = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion(
                id: id,
                shopName: shopName,
                shopId: shopId,
                ownerName: ownerName,
                digits: digits,
                theme: theme,
                lang: lang,
                langPending: langPending,
                configured: configured,
                cacheJson: cacheJson,
                infoJson: infoJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> shopName = const Value.absent(),
                Value<String?> shopId = const Value.absent(),
                Value<String> ownerName = const Value.absent(),
                Value<String> digits = const Value.absent(),
                Value<String> theme = const Value.absent(),
                Value<String?> lang = const Value.absent(),
                Value<bool> langPending = const Value.absent(),
                Value<bool> configured = const Value.absent(),
                Value<String?> cacheJson = const Value.absent(),
                Value<String?> infoJson = const Value.absent(),
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SettingsCompanion.insert(
                id: id,
                shopName: shopName,
                shopId: shopId,
                ownerName: ownerName,
                digits: digits,
                theme: theme,
                lang: lang,
                langPending: langPending,
                configured: configured,
                cacheJson: cacheJson,
                infoJson: infoJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingsRow>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, SettingsRow>(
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

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingsRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingsRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingsRow>),
      SettingsRow,
      PrefetchHooks Function()
    >;
typedef $$TxnInfoTableCreateCompanionBuilder = TxnInfoCompanion Function({
  required String txnId,
  required String phone,
  required String name,
  Value<String> address,
  Value<String> remarks,
  required int createdAt,
  Value<String> writer,
  Value<int> rowid,
});
typedef $$TxnInfoTableUpdateCompanionBuilder = TxnInfoCompanion Function({
  Value<String> txnId,
  Value<String> phone,
  Value<String> name,
  Value<String> address,
  Value<String> remarks,
  Value<int> createdAt,
  Value<String> writer,
  Value<int> rowid,
});

class $$TxnInfoTableFilterComposer
    extends Composer<_$AppDatabase, $TxnInfoTable> {
  $$TxnInfoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get txnId => $composableBuilder(
    column: $table.txnId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remarks => $composableBuilder(
    column: $table.remarks,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get writer => $composableBuilder(
    column: $table.writer,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TxnInfoTableOrderingComposer
    extends Composer<_$AppDatabase, $TxnInfoTable> {
  $$TxnInfoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get txnId => $composableBuilder(
    column: $table.txnId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remarks => $composableBuilder(
    column: $table.remarks,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get writer => $composableBuilder(
    column: $table.writer,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TxnInfoTableAnnotationComposer
    extends Composer<_$AppDatabase, $TxnInfoTable> {
  $$TxnInfoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get txnId =>
      $composableBuilder(column: $table.txnId, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get remarks =>
      $composableBuilder(column: $table.remarks, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get writer =>
      $composableBuilder(column: $table.writer, builder: (column) => column);
}

class $$TxnInfoTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TxnInfoTable,
          TxnInfoRow,
          $$TxnInfoTableFilterComposer,
          $$TxnInfoTableOrderingComposer,
          $$TxnInfoTableAnnotationComposer,
          $$TxnInfoTableCreateCompanionBuilder,
          $$TxnInfoTableUpdateCompanionBuilder,
          (
            TxnInfoRow,
            BaseReferences<_$AppDatabase, $TxnInfoTable, TxnInfoRow>,
          ),
          TxnInfoRow,
          PrefetchHooks Function()
        > {
  $$TxnInfoTableTableManager(_$AppDatabase db, $TxnInfoTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TxnInfoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TxnInfoTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TxnInfoTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> txnId = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<String> remarks = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<String> writer = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TxnInfoCompanion(
                txnId: txnId,
                phone: phone,
                name: name,
                address: address,
                remarks: remarks,
                createdAt: createdAt,
                writer: writer,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String txnId,
                required String phone,
                required String name,
                Value<String> address = const Value.absent(),
                Value<String> remarks = const Value.absent(),
                required int createdAt,
                Value<String> writer = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TxnInfoCompanion.insert(
                txnId: txnId,
                phone: phone,
                name: name,
                address: address,
                remarks: remarks,
                createdAt: createdAt,
                writer: writer,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TxnInfoTable, TxnInfoRow>(table),
                  BaseReferences<_$AppDatabase, $TxnInfoTable, TxnInfoRow>(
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

typedef $$TxnInfoTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TxnInfoTable,
      TxnInfoRow,
      $$TxnInfoTableFilterComposer,
      $$TxnInfoTableOrderingComposer,
      $$TxnInfoTableAnnotationComposer,
      $$TxnInfoTableCreateCompanionBuilder,
      $$TxnInfoTableUpdateCompanionBuilder,
      (TxnInfoRow, BaseReferences<_$AppDatabase, $TxnInfoTable, TxnInfoRow>),
      TxnInfoRow,
      PrefetchHooks Function()
    >;
typedef $$PhotosTableCreateCompanionBuilder = PhotosCompanion Function({
  required String id,
  required String phone,
  required String kind,
  required String contentType,
  required Uint8List bytes,
  required int createdAt,
  Value<int> rowid,
});
typedef $$PhotosTableUpdateCompanionBuilder = PhotosCompanion Function({
  Value<String> id,
  Value<String> phone,
  Value<String> kind,
  Value<String> contentType,
  Value<Uint8List> bytes,
  Value<int> createdAt,
  Value<int> rowid,
});

class $$PhotosTableFilterComposer
    extends Composer<_$AppDatabase, $PhotosTable> {
  $$PhotosTableFilterComposer({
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

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentType => $composableBuilder(
    column: $table.contentType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PhotosTableOrderingComposer
    extends Composer<_$AppDatabase, $PhotosTable> {
  $$PhotosTableOrderingComposer({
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

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentType => $composableBuilder(
    column: $table.contentType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PhotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $PhotosTable> {
  $$PhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get contentType => $composableBuilder(
    column: $table.contentType,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PhotosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PhotosTable,
          PhotoRow,
          $$PhotosTableFilterComposer,
          $$PhotosTableOrderingComposer,
          $$PhotosTableAnnotationComposer,
          $$PhotosTableCreateCompanionBuilder,
          $$PhotosTableUpdateCompanionBuilder,
          (PhotoRow, BaseReferences<_$AppDatabase, $PhotosTable, PhotoRow>),
          PhotoRow,
          PrefetchHooks Function()
        > {
  $$PhotosTableTableManager(_$AppDatabase db, $PhotosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> phone = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> contentType = const Value.absent(),
                Value<Uint8List> bytes = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PhotosCompanion(
                id: id,
                phone: phone,
                kind: kind,
                contentType: contentType,
                bytes: bytes,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String phone,
                required String kind,
                required String contentType,
                required Uint8List bytes,
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => PhotosCompanion.insert(
                id: id,
                phone: phone,
                kind: kind,
                contentType: contentType,
                bytes: bytes,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PhotosTable, PhotoRow>(table),
                  BaseReferences<_$AppDatabase, $PhotosTable, PhotoRow>(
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

typedef $$PhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PhotosTable,
      PhotoRow,
      $$PhotosTableFilterComposer,
      $$PhotosTableOrderingComposer,
      $$PhotosTableAnnotationComposer,
      $$PhotosTableCreateCompanionBuilder,
      $$PhotosTableUpdateCompanionBuilder,
      (PhotoRow, BaseReferences<_$AppDatabase, $PhotosTable, PhotoRow>),
      PhotoRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db, _db.transactions);
  $$TxnLegsTableTableManager get txnLegs =>
      $$TxnLegsTableTableManager(_db, _db.txnLegs);
  $$PeopleTableTableManager get people =>
      $$PeopleTableTableManager(_db, _db.people);
  $$LoansTableTableManager get loans =>
      $$LoansTableTableManager(_db, _db.loans);
  $$LoanEventsTableTableManager get loanEvents =>
      $$LoanEventsTableTableManager(_db, _db.loanEvents);
  $$SessionTableTableManager get session =>
      $$SessionTableTableManager(_db, _db.session);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$TxnInfoTableTableManager get txnInfo =>
      $$TxnInfoTableTableManager(_db, _db.txnInfo);
  $$PhotosTableTableManager get photos =>
      $$PhotosTableTableManager(_db, _db.photos);
}

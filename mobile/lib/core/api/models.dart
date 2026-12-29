// API models. JSON keys are the API's snake_case keys (docs/api/openapi.yaml).
// Integers are parsed leniently: Postgres bigint can arrive as a string.

typedef Json = Map<String, dynamic>;

int asInt(Object? v) => switch (v) {
      int i => i,
      num n => n.toInt(),
      String s => int.tryParse(s) ?? num.tryParse(s)?.toInt() ?? 0,
      _ => 0,
    };

String asStr(Object? v) => v == null ? '' : '$v';

String? asStrOrNull(Object? v) => v == null ? null : '$v';

List<Json> _list(Object? v) => v is List ? v.cast<Json>() : const [];

class LoginResult {
  const LoginResult({
    required this.token,
    required this.role,
    required this.userId,
    required this.shopId,
    required this.name,
    required this.shopName,
    this.lang,
    this.hasLang = false,
  });
  factory LoginResult.fromJson(Json j) => LoginResult(
        token: asStr(j['token']),
        role: asStr(j['role']),
        userId: asStr(j['user_id']),
        shopId: asStr(j['shop_id']),
        name: asStr(j['name']),
        shopName: asStr(j['shop_name']),
        lang: j['lang'] is String ? j['lang'] as String : null,
        hasLang: j.containsKey('lang'),
      );
  final String token, role, userId, shopId, name, shopName;

  /// The account's ভাষা (ADR-0026), null when never chosen. [hasLang] is false for older servers.
  final String? lang;
  final bool hasLang;
}

class Balances {
  const Balances({
    required this.pockets,
    required this.lendOpen,
    required this.borrowOpen,
    required this.lendCount,
    required this.borrowCount,
    required this.configured,
    this.dataEpoch,
  });
  factory Balances.fromJson(Json j) => Balances(
        pockets: {for (final e in ((j['pockets'] as Map?) ?? const {}).entries) '${e.key}': asInt(e.value)},
        lendOpen: asInt(j['lend_open']),
        borrowOpen: asInt(j['borrow_open']),
        lendCount: asInt(j['lend_count']),
        borrowCount: asInt(j['borrow_count']),
        configured: j['configured'] == true,
        dataEpoch: j['data_epoch'] is num ? asInt(j['data_epoch']) : null,
      );
  final Map<String, int> pockets;
  final int lendOpen, borrowOpen, lendCount, borrowCount;
  final bool configured;

  /// How many test resets the shop has had (ADR-0024); null from older servers.
  final int? dataEpoch;
}

class TodayTotals {
  const TodayTotals({
    this.salePaisa = 0,
    this.cashOutPaisa = 0,
    this.lendPaisa = 0,
    this.borrowPaisa = 0,
    this.txnCount = 0,
  });
  factory TodayTotals.fromJson(Json j) => TodayTotals(
        salePaisa: asInt(j['sale_paisa']),
        cashOutPaisa: asInt(j['cash_out_paisa']),
        lendPaisa: asInt(j['lend_paisa']),
        borrowPaisa: asInt(j['borrow_paisa']),
        txnCount: asInt(j['txn_count']),
      );
  final int salePaisa, cashOutPaisa, lendPaisa, borrowPaisa, txnCount;
  Json toJson() => {
        'sale_paisa': salePaisa,
        'cash_out_paisa': cashOutPaisa,
        'lend_paisa': lendPaisa,
        'borrow_paisa': borrowPaisa,
        'txn_count': txnCount,
      };
}

class CachedPerson {
  const CachedPerson({required this.id, required this.name, this.phone = '', this.writer});
  factory CachedPerson.fromJson(Json j) => CachedPerson(
        id: asStr(j['id']),
        name: asStr(j['name']),
        phone: asStr(j['phone']),
        writer: asStrOrNull(j['writer']),
      );
  final String id, name, phone;
  final String? writer;
  Json toJson() => {'id': id, 'name': name, 'phone': phone, if (writer != null) 'writer': writer};
}

class CachedLoanEvent {
  const CachedLoanEvent({required this.id, required this.type, required this.amountPaisa, required this.at, this.writer});
  factory CachedLoanEvent.fromJson(Json j) => CachedLoanEvent(
        id: asStr(j['id']),
        type: asStr(j['type']),
        amountPaisa: asInt(j['amount_paisa']),
        at: asStr(j['at']),
        writer: asStrOrNull(j['writer']),
      );
  final String id, type, at;
  final int amountPaisa;
  final String? writer;
  Json toJson() => {'id': id, 'type': type, 'amount_paisa': amountPaisa, 'at': at, if (writer != null) 'writer': writer};
}

class CachedLoan {
  const CachedLoan({
    required this.id,
    required this.personId,
    required this.personName,
    required this.direction,
    required this.principalPaisa,
    required this.remainingPaisa,
    required this.pocketId,
    required this.openedAt,
    this.dueAt,
    this.closedAt,
    required this.status,
    this.writer,
    this.events = const [],
  });
  factory CachedLoan.fromJson(Json j) => CachedLoan(
        id: asStr(j['id']),
        personId: asStr(j['person_id']),
        personName: asStr(j['person_name']),
        direction: asStr(j['direction']),
        principalPaisa: asInt(j['principal_paisa']),
        remainingPaisa: asInt(j['remaining_paisa']),
        pocketId: asStr(j['pocket_id']),
        openedAt: asStr(j['opened_at']),
        dueAt: asStrOrNull(j['due_at']),
        closedAt: asStrOrNull(j['closed_at']),
        status: asStr(j['status']),
        writer: asStrOrNull(j['writer']),
        events: _list(j['events']).map(CachedLoanEvent.fromJson).toList(),
      );
  final String id, personId, personName, direction, pocketId, openedAt, status;
  final int principalPaisa, remainingPaisa;
  final String? dueAt, closedAt, writer;
  final List<CachedLoanEvent> events;

  CachedLoan copyWith({int? remainingPaisa, String? status, List<CachedLoanEvent>? events}) => CachedLoan(
        id: id,
        personId: personId,
        personName: personName,
        direction: direction,
        principalPaisa: principalPaisa,
        remainingPaisa: remainingPaisa ?? this.remainingPaisa,
        pocketId: pocketId,
        openedAt: openedAt,
        dueAt: dueAt,
        closedAt: closedAt,
        status: status ?? this.status,
        writer: writer,
        events: events ?? this.events,
      );

  Json toJson() => {
        'id': id,
        'person_id': personId,
        'person_name': personName,
        'direction': direction,
        'principal_paisa': principalPaisa,
        'remaining_paisa': remainingPaisa,
        'pocket_id': pocketId,
        'opened_at': openedAt,
        if (dueAt != null) 'due_at': dueAt,
        'closed_at': closedAt,
        'status': status,
        if (writer != null) 'writer': writer,
        'events': [for (final e in events) e.toJson()],
      };
}

/// The server copy kept on the phone; same JSON as the web's `LedgerCache`.
class LedgerCache {
  const LedgerCache({
    required this.pockets,
    required this.today,
    required this.lendOpen,
    required this.borrowOpen,
    required this.lendCount,
    required this.borrowCount,
    required this.configured,
    this.people = const [],
    this.loans = const [],
    this.dataEpoch,
  });
  factory LedgerCache.fromJson(Json j) => LedgerCache(
        pockets: {for (final e in ((j['pockets'] as Map?) ?? const {}).entries) '${e.key}': asInt(e.value)},
        today: TodayTotals.fromJson((j['today'] as Map?)?.cast<String, dynamic>() ?? const {}),
        lendOpen: asInt(j['lend_open']),
        borrowOpen: asInt(j['borrow_open']),
        lendCount: asInt(j['lend_count']),
        borrowCount: asInt(j['borrow_count']),
        configured: j['configured'] == true,
        people: _list(j['people']).map(CachedPerson.fromJson).toList(),
        loans: _list(j['loans']).map(CachedLoan.fromJson).toList(),
        dataEpoch: j['data_epoch'] is num ? asInt(j['data_epoch']) : null,
      );
  final Map<String, int> pockets;
  final TodayTotals today;
  final int lendOpen, borrowOpen, lendCount, borrowCount;
  final bool configured;
  final List<CachedPerson> people;
  final List<CachedLoan> loans;

  /// The shop's reset count when this was cached (ADR-0024).
  final int? dataEpoch;
  Json toJson() => {
        'pockets': pockets,
        'today': today.toJson(),
        'lend_open': lendOpen,
        'borrow_open': borrowOpen,
        'lend_count': lendCount,
        'borrow_count': borrowCount,
        'configured': configured,
        'people': [for (final p in people) p.toJson()],
        'loans': [for (final l in loans) l.toJson()],
        if (dataEpoch != null) 'data_epoch': dataEpoch,
      };
}

/// Body of POST /api/sync. Rows are already in the API's snake_case shape.
class SyncPayload {
  const SyncPayload({
    required this.deviceId,
    required this.transactions,
    required this.legs,
    required this.people,
    required this.loans,
    required this.loanEvents,
    this.txnInfo = const [],
    this.dataEpoch,
  });
  final String deviceId;
  final List<Json> transactions, legs, people, loans, loanEvents, txnInfo;

  /// The cached reset count (ADR-0024); the server refuses the sync with data_reset when it is old.
  final int? dataEpoch;

  /// As the web: a তথ্য row never makes a payload on its own (sync-protocol §6).
  bool get isEmpty => transactions.isEmpty && people.isEmpty && loans.isEmpty && loanEvents.isEmpty;
  Json toJson() => {
        'device_id': deviceId,
        if (dataEpoch != null) 'data_epoch': dataEpoch,
        'transactions': transactions,
        'legs': legs,
        'people': people,
        'loans': loans,
        'loan_events': loanEvents,
        'txn_info': txnInfo,
      };
}

class Accepted {
  const Accepted({
    this.transactions = const [],
    this.legs = const [],
    this.people = const [],
    this.loans = const [],
    this.loanEvents = const [],
    this.txnInfo = const [],
  });
  factory Accepted.fromJson(Json j) {
    List<String> ids(String k) => ((j[k] as List?) ?? const []).map(asStr).toList();
    return Accepted(
      transactions: ids('transactions'),
      legs: ids('legs'),
      people: ids('people'),
      loans: ids('loans'),
      loanEvents: ids('loan_events'),
      txnInfo: ids('txn_info'),
    );
  }
  final List<String> transactions, legs, people, loans, loanEvents, txnInfo;
}

class Rejection {
  const Rejection(this.id, this.reason);
  factory Rejection.fromJson(Json j) => Rejection(asStr(j['id']), asStr(j['reason']));
  final String id, reason;
}

class SyncResponse {
  const SyncResponse({required this.accepted, required this.rejected});
  factory SyncResponse.fromJson(Json j) => SyncResponse(
        accepted: Accepted.fromJson((j['accepted'] as Map?)?.cast<String, dynamic>() ?? const {}),
        rejected: _list(j['rejected']).map(Rejection.fromJson).toList(),
      );
  final Accepted accepted;
  final List<Rejection> rejected;
}

class Me {
  const Me({
    required this.id,
    required this.shopId,
    required this.name,
    required this.phone,
    required this.role,
    required this.shopName,
    required this.pin,
    this.lastExportAt,
    this.owner = false,
    this.resetAllowed = false,
    this.lang,
    this.hasLang = false,
  });
  factory Me.fromJson(Json j) => Me(
        id: asStr(j['id']),
        shopId: asStr(j['shop_id']),
        name: asStr(j['name']),
        phone: asStr(j['phone']),
        role: asStr(j['role']),
        shopName: asStr(j['shop_name']),
        pin: asStr(j['pin']),
        lastExportAt: j['last_export_at'] == null ? null : asStr(j['last_export_at']),
        owner: j['owner'] == true,
        resetAllowed: j['reset_allowed'] == true,
        lang: j['lang'] is String ? j['lang'] as String : null,
        hasLang: j.containsKey('lang'),
      );
  final String id, shopId, name, phone, role, shopName, pin;

  /// The account's ভাষা (ADR-0026), null when never chosen. [hasLang] is false for older servers.
  final String? lang;
  final bool hasLang;

  /// The owner, while the server allows the testing-only reset (ADR-0024).
  final bool resetAllowed;

  /// The shop's owner (ADR-0022); false for other admins, staff and older servers.
  final bool owner;

  /// When the owner last downloaded the backup file (ADR-0020); null for staff or never.
  final String? lastExportAt;
}

class Person {
  const Person({required this.id, required this.name, required this.phone, required this.createdAt, required this.writer});
  factory Person.fromJson(Json j) => Person(
        id: asStr(j['id']),
        name: asStr(j['name']),
        phone: asStr(j['phone']),
        createdAt: asStr(j['created_at']),
        writer: asStr(j['writer']),
      );
  final String id, name, phone, createdAt, writer;
  CachedPerson toCached() => CachedPerson(id: id, name: name, phone: phone, writer: writer);
}

class StaffActivity {
  const StaffActivity({required this.at, required this.kind, required this.detail, required this.amountPaisa, required this.phone});
  factory StaffActivity.fromJson(Json j) => StaffActivity(
        at: asStr(j['at']),
        kind: asStr(j['kind']),
        detail: asStr(j['detail']),
        amountPaisa: asInt(j['amount_paisa']),
        phone: asStr(j['phone']),
      );
  final String at, kind, detail, phone;
  final int amountPaisa;
}

class StaffMember {
  const StaffMember({
    required this.id,
    required this.name,
    required this.phone,
    required this.pin,
    required this.createdAt,
    required this.txnCount,
    required this.cashInPaisa,
    required this.cashOutPaisa,
    required this.flexiPaisa,
    required this.lendCount,
    required this.borrowCount,
    required this.personCount,
    required this.lastAt,
    required this.activity,
    this.active = true,
    this.role = 'employee',
    this.canManage = true,
    this.canSetRole = false,
  });
  factory StaffMember.fromJson(Json j) => StaffMember(
        id: asStr(j['id']),
        name: asStr(j['name']),
        phone: asStr(j['phone']),
        pin: asStr(j['pin']),
        createdAt: asStr(j['created_at']),
        txnCount: asInt(j['txn_count']),
        cashInPaisa: asInt(j['cash_in_paisa']),
        cashOutPaisa: asInt(j['cash_out_paisa']),
        flexiPaisa: asInt(j['flexi_paisa']),
        lendCount: asInt(j['lend_count']),
        borrowCount: asInt(j['borrow_count']),
        personCount: asInt(j['person_count']),
        lastAt: asStrOrNull(j['last_at']),
        activity: _list(j['activity']).map(StaffActivity.fromJson).toList(),
        active: j['active'] != false,
        role: j['role'] == 'admin' ? 'admin' : 'employee',
        canManage: j['can_manage'] != false,
        canSetRole: j['can_set_role'] == true,
      );
  final String id, name, phone, pin, createdAt;
  final int txnCount, cashInPaisa, cashOutPaisa, flexiPaisa, lendCount, borrowCount, personCount;
  final String? lastAt;
  final List<StaffActivity> activity;

  /// false = switched off by the owner (ADR-0014); only `employees(all: true)` lists them.
  final bool active;

  /// ADR-0022: `admin` or `employee`; whether the caller may edit / switch off this row, and change its role.
  /// Older servers leave them out: an employee the caller may manage.
  final String role;
  final bool canManage, canSetRole;
  bool get isAdmin => role == 'admin';

  StaffMember copyWith({String? name, String? phone, String? pin, bool? active, String? role}) => StaffMember(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        pin: pin ?? this.pin,
        createdAt: createdAt,
        txnCount: txnCount,
        cashInPaisa: cashInPaisa,
        cashOutPaisa: cashOutPaisa,
        flexiPaisa: flexiPaisa,
        lendCount: lendCount,
        borrowCount: borrowCount,
        personCount: personCount,
        lastAt: lastAt,
        activity: activity,
        active: active ?? this.active,
        role: role ?? this.role,
        canManage: canManage,
        canSetRole: canSetRole,
      );
}

class ReportLine {
  const ReportLine({
    required this.id,
    required this.txnType,
    required this.amountPaisa,
    required this.createdAt,
    required this.actor,
    required this.pocketId,
    required this.phone,
    required this.party,
    this.pending = false,
    this.status = 'active',
    this.edited = false,
  });
  factory ReportLine.fromJson(Json j) => ReportLine(
        id: asStr(j['id']),
        txnType: asStr(j['txn_type']),
        amountPaisa: asInt(j['amount_paisa']),
        createdAt: asStr(j['created_at']),
        actor: asStr(j['actor']),
        pocketId: asStr(j['pocket_id']),
        phone: asStr(j['phone']),
        party: asStr(j['party']),
        status: j['status'] == 'void' ? 'void' : 'active',
        edited: j['edited'] == true,
      );
  final String id, txnType, createdAt, actor, pocketId, phone, party;
  final int amountPaisa;

  /// A local row not yet on the server (web: `pending: true`).
  final bool pending;

  /// `void` for a বাতিল line (sent only with `voided=1`); it never counts (ADR-0017).
  final String status;
  final bool edited;
  bool get isVoid => status == 'void';

  ReportLine copyWith({int? amountPaisa, String? pocketId, String? phone, String? party, String? status, bool? edited}) => ReportLine(
        id: id,
        txnType: txnType,
        amountPaisa: amountPaisa ?? this.amountPaisa,
        createdAt: createdAt,
        actor: actor,
        pocketId: pocketId ?? this.pocketId,
        phone: phone ?? this.phone,
        party: party ?? this.party,
        pending: pending,
        status: status ?? this.status,
        edited: edited ?? this.edited,
      );
}

/// What an owner edit of an entry sends and gets back (`POST /api/transactions/{id}/edit`).
class EntryChange {
  const EntryChange({required this.amountPaisa, required this.pocketId, required this.phone, required this.party});
  factory EntryChange.fromJson(Json j) => EntryChange(
        amountPaisa: asInt(j['amount_paisa']),
        pocketId: asStr(j['pocket_id']),
        phone: asStr(j['phone']),
        party: asStr(j['party']),
      );
  final int amountPaisa;
  final String pocketId, phone, party;
  Json toJson() => {'amount_paisa': amountPaisa, 'pocket_id': pocketId, 'phone': phone, 'party': party};
}

/// One row of `GET /api/edits`: what changed, by whom, when.
class EditRecord {
  const EditRecord({required this.action, required this.before, required this.after, required this.actor, required this.at});
  factory EditRecord.fromJson(Json j) => EditRecord(
        action: asStr(j['action']),
        before: (j['before'] as Map?)?.cast<String, dynamic>() ?? const {},
        after: (j['after'] as Map?)?.cast<String, dynamic>() ?? const {},
        actor: asStr(j['actor']),
        at: asStr(j['at']),
      );
  final String action, actor, at;
  final Json before, after;
}

class ReportDay {
  const ReportDay({required this.date, required this.lines});
  factory ReportDay.fromJson(Json j) =>
      ReportDay(date: asStr(j['date']), lines: _list(j['lines']).map(ReportLine.fromJson).toList());
  final String date;
  final List<ReportLine> lines;
}

class AppVersion {
  const AppVersion({required this.minBuild, required this.latestBuild, required this.storeUrl});
  factory AppVersion.fromJson(Json j) {
    final a = (j['android'] as Map?)?.cast<String, dynamic>() ?? const {};
    return AppVersion(
      minBuild: asInt(a['min_build']),
      latestBuild: asInt(a['latest_build']),
      storeUrl: asStr(a['store_url']),
    );
  }
  final int minBuild, latestBuild;
  final String storeUrl;
}

// ---- তথ্য (docs/api/reference.md, ADR-0013) ----

/// One row of `GET /api/info`.
class InfoRecord {
  const InfoRecord({
    required this.txnId,
    required this.date,
    required this.createdAt,
    required this.txnType,
    required this.amountPaisa,
    required this.pocketId,
    required this.status,
    required this.phone,
    required this.name,
    required this.address,
    required this.remarks,
    required this.writer,
    required this.photoCount,
    this.pending = false,
  });
  factory InfoRecord.fromJson(Json j) => InfoRecord(
        txnId: asStr(j['txn_id']),
        date: asStr(j['date']),
        createdAt: asInt(j['created_at']),
        txnType: asStr(j['txn_type']),
        amountPaisa: asInt(j['amount_paisa']),
        pocketId: asStr(j['pocket_id']),
        status: asStr(j['status']),
        phone: asStr(j['phone']),
        name: asStr(j['name']),
        address: asStr(j['address']),
        remarks: asStr(j['remarks']),
        writer: asStr(j['writer']),
        photoCount: asInt(j['photo_count']),
      );
  Json toJson() => {
        'txn_id': txnId,
        'date': date,
        'created_at': createdAt,
        'txn_type': txnType,
        'amount_paisa': amountPaisa,
        'pocket_id': pocketId,
        'status': status,
        'phone': phone,
        'name': name,
        'address': address,
        'remarks': remarks,
        'writer': writer,
        'photo_count': photoCount,
      };
  final String txnId, date, txnType, pocketId, status, phone, name, address, remarks, writer;
  final int createdAt, amountPaisa, photoCount;

  /// Still in the phone's outbox (not from the server, not cached).
  final bool pending;

  InfoRecord copyWith({bool? pending, String? name, String? address, String? remarks}) => InfoRecord(
        txnId: txnId,
        date: date,
        createdAt: createdAt,
        txnType: txnType,
        amountPaisa: amountPaisa,
        pocketId: pocketId,
        status: status,
        phone: phone,
        name: name ?? this.name,
        address: address ?? this.address,
        remarks: remarks ?? this.remarks,
        writer: writer,
        photoCount: photoCount,
        pending: pending ?? this.pending,
      );
}

/// GET /api/opening (ADR-0019): the active শুরুর হিসাব, or [id] null.
class Opening {
  const Opening({required this.id, required this.pockets});
  factory Opening.fromJson(Json j) => Opening(
        id: j['id'] == null ? null : asStr(j['id']),
        pockets: {for (final e in ((j['pockets'] as Map?) ?? const {}).entries) '${e.key}': asInt(e.value)},
      );
  final String? id;
  final Map<String, int> pockets;
}

class CustomerPhoto {
  const CustomerPhoto({required this.id, required this.kind, required this.createdAt});
  factory CustomerPhoto.fromJson(Json j) =>
      CustomerPhoto(id: asStr(j['id']), kind: asStr(j['kind']), createdAt: asInt(j['created_at']));
  final String id, kind;
  final int createdAt;
}

/// `GET /api/customers/{phone}`. [photos] is always empty for staff.
class CustomerLookup {
  const CustomerLookup({
    required this.found,
    this.phone = '',
    this.name = '',
    this.address = '',
    this.photoCount = 0,
    this.photos = const [],
  });
  factory CustomerLookup.fromJson(Json j) => CustomerLookup(
        found: j['found'] == true,
        phone: asStr(j['phone']),
        name: asStr(j['name']),
        address: asStr(j['address']),
        photoCount: asInt(j['photo_count']),
        photos: _list(j['photos']).map(CustomerPhoto.fromJson).toList(),
      );
  final bool found;
  final String phone, name, address;
  final int photoCount;
  final List<CustomerPhoto> photos;
}

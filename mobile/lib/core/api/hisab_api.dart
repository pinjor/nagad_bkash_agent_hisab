import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../auth/token_store.dart';
import '../config.dart';
import 'api_error.dart';
import 'models.dart';

/// Typed client for the Hisab API (docs/api/reference.md).
/// Adds `Authorization: Bearer <token>` when logged in. A 401 from any call
/// except login/logout fires [onUnauthorized] (spec §7.3: the app shows login).
class HisabApi {
  HisabApi(this._dio, this._tokens, {this.onUnauthorized});

  /// A Dio set up for the configured API base.
  static Dio defaultDio() => Dio(BaseOptions(
        baseUrl: AppConfig.apiBase,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 20),
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
      ));

  final Dio _dio;
  final TokenStore _tokens;
  void Function()? onUnauthorized;

  Future<Object?> _call(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool reportUnauthorized = true,
    String? contentType,
    ResponseType? responseType,
  }) async {
    final token = await _tokens.read();
    try {
      final res = await _dio.request<Object?>(
        path,
        data: body,
        queryParameters: query,
        options: Options(
          method: method,
          contentType: contentType,
          responseType: responseType,
          headers: {if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token'},
        ),
      );
      return res.data;
    } on DioException catch (e) {
      final res = e.response;
      if (res == null) throw const ApiError(0, 'network');
      final data = res.data;
      final code = data is Map && data['error'] is String ? data['error'] as String : 'failed';
      final status = res.statusCode ?? 0;
      if (status == 401 && reportUnauthorized) onUnauthorized?.call();
      throw ApiError(status, code);
    }
  }

  Future<Json> _json(String method, String path, {Object? body, Map<String, dynamic>? query}) async =>
      ((await _call(method, path, body: body, query: query)) as Map?)?.cast<String, dynamic>() ?? const {};

  Future<List<Json>> _jsonList(String path) async =>
      ((await _call('GET', path)) as List?)?.cast<Json>() ?? const [];

  // ---- auth ----

  Future<LoginResult> login(String phone, String pin) async {
    final data = await _call('POST', '/api/login', body: {'phone': phone, 'pin': pin}, reportUnauthorized: false);
    final result = LoginResult.fromJson((data as Map).cast<String, dynamic>());
    await _tokens.write(result.token);
    return result;
  }

  /// Ends the session on the server if it can; the local token is cleared either way.
  Future<void> logout() async {
    try {
      await _call('POST', '/api/logout', reportUnauthorized: false);
    } on ApiError {
      // অফলাইনেও বের হবে (web Settings.tsx)
    } finally {
      await _tokens.clear();
    }
  }

  Future<Me> me() async => Me.fromJson(await _json('GET', '/api/me'));

  Future<void> checkPin(String pin) => _call('POST', '/api/pin/check', body: {'pin': pin});

  /// Testing only (ADR-0024): erases the shop's data. Returns the shop's new reset count.
  Future<int> resetShop({required String pin, required String confirm}) async =>
      asInt((await _json('POST', '/api/reset', body: {'pin': pin, 'confirm': confirm}))['data_epoch']);

  Future<void> changePin(String current, String next) =>
      _call('POST', '/api/pin', body: {'current': current, 'next': next});

  Future<String> setOwnPhone(String phone) async =>
      asStr((await _json('POST', '/api/me/phone', body: {'phone': phone}))['phone']);

  Future<String> setOwnName(String name) async =>
      asStr((await _json('POST', '/api/me/name', body: {'name': name}))['name']);

  /// ভাষা on the caller's own account (ADR-0026).
  Future<void> setLang(String code) => _call('POST', '/api/me/lang', body: {'lang': code});

  Future<String> renameShop(String name) async =>
      asStr((await _json('PATCH', '/api/shop', body: {'name': name}))['shop_name']);

  // ---- ledger ----

  Future<Balances> balances() async => Balances.fromJson(await _json('GET', '/api/balances'));

  Future<TodayTotals> today() async => TodayTotals.fromJson(await _json('GET', '/api/today'));

  Future<List<Person>> people() async => (await _jsonList('/api/people')).map(Person.fromJson).toList();

  Future<List<CachedLoan>> loans() async => (await _jsonList('/api/loans')).map(CachedLoan.fromJson).toList();

  /// Same query as the web: range, kind and pocket always; from/to when set.
  Future<List<ReportDay>> reportDays({
    String range = '7',
    String kind = '',
    String pocket = '',
    String? from,
    String? to,
    bool voided = false,
  }) async {
    final body = await _json('GET', '/api/reports/days', query: {
      'range': range,
      'kind': kind,
      'pocket': pocket,
      if (from != null && from.isNotEmpty) 'from': from,
      if (to != null && to.isNotEmpty) 'to': to,
      if (voided) 'voided': '1',
    });
    return ((body['days'] as List?) ?? const []).cast<Json>().map(ReportDay.fromJson).toList();
  }

  Future<SyncResponse> sync(SyncPayload p) async =>
      SyncResponse.fromJson(await _json('POST', '/api/sync', body: p.toJson()));

  Future<void> voidTransaction(String id) => _call('POST', '/api/transactions/$id/void', body: const <String, dynamic>{});

  /// Owner only (ADR-0017): change a টাকা ঢুকেছে / বের হয়েছে / ফ্লেক্সিলোড entry in place.
  Future<EntryChange> editEntry(String id, EntryChange change) async =>
      EntryChange.fromJson(await _json('POST', '/api/transactions/$id/edit', body: change.toJson()));

  // ---- খাতা owner edit and বাতিল (ADR-0018) ----

  Future<void> editPerson(String id, {required String name, required String phone}) =>
      _call('POST', '/api/people/$id/edit', body: {'name': name, 'phone': phone});

  /// Every active loan of the person becomes বাতিল with its repayments; the person is hidden.
  Future<void> deletePerson(String id) => _call('POST', '/api/people/$id/delete', body: const <String, dynamic>{});

  /// [dueAt]: epoch ms, or null for no due date.
  Future<void> editLoan(String id, {required int principalPaisa, required String pocketId, required int? dueAt}) =>
      _call('POST', '/api/loans/$id/edit', body: {'principal_paisa': principalPaisa, 'pocket_id': pocketId, 'due_at': dueAt});

  Future<void> voidLoan(String id) => _call('POST', '/api/loans/$id/void', body: const <String, dynamic>{});

  Future<void> voidRepayment(String id) => _call('POST', '/api/loan-events/$id/void', body: const <String, dynamic>{});

  // ---- তথ্য and শুরুর হিসাব owner edit (ADR-0019) ----

  /// The phone stays; photos belong to it.
  Future<void> editInfo(String txnId, {required String name, required String address, required String remarks}) =>
      _call('POST', '/api/info/$txnId/edit', body: {'name': name, 'address': address, 'remarks': remarks});

  /// The active শুরুর হিসাব: its id (null when there is none) and each pocket's amount.
  Future<Opening> opening() async => Opening.fromJson(await _json('GET', '/api/opening'));

  /// Sets the named pockets' opening amounts; the others stay.
  Future<void> editOpening(Map<String, int> pockets) => _call('POST', '/api/opening/edit', body: {'pockets': pockets});

  /// Owner only: the change history of one record.
  Future<List<EditRecord>> edits(String entity, String id) async {
    final rows = await _call('GET', '/api/edits', query: {'entity': entity, 'id': id});
    return ((rows as List?) ?? const []).cast<Json>().map(EditRecord.fromJson).toList();
  }

  // ---- staff ----

  /// Active staff; [all] adds switched-off staff (`active: false`, ADR-0014).
  Future<List<StaffMember>> employees({bool all = false}) async {
    final rows = (await _call('GET', '/api/employees', query: all ? {'all': '1'} : null)) as List?;
    return (rows?.cast<Json>() ?? const []).map(StaffMember.fromJson).toList();
  }

  Future<String> setEmployeeName(String id, String name) async =>
      asStr((await _json('POST', '/api/employees/$id/name', body: {'name': name}))['name']);

  /// Off: they are logged out everywhere and can't log in; their entries stay.
  Future<void> setEmployeeActive(String id, bool active) =>
      _call('POST', '/api/employees/$id/active', body: {'active': active});

  /// [role] goes only when given: the owner picks কর্মচারী or অ্যাডমিন (ADR-0022).
  Future<void> addEmployee({required String name, required String phone, required String pin, String? role}) =>
      _call('POST', '/api/employees', body: {'name': name, 'phone': phone, 'pin': pin, 'role': ?role});

  /// Owner only (ADR-0022): makes an active staff member `admin` or `employee`; returns the saved role.
  Future<String> setEmployeeRole(String id, String role) async =>
      asStr((await _json('POST', '/api/employees/$id/role', body: {'role': role}))['role']);

  /// Returns the saved PIN (falls back to [pin], as the web does).
  Future<String> setEmployeePin(String id, String pin) async {
    final saved = asStr((await _json('POST', '/api/employees/$id/pin', body: {'pin': pin}))['pin']);
    return saved.isEmpty ? pin : saved;
  }

  Future<String> setEmployeePhone(String id, String phone) async =>
      asStr((await _json('POST', '/api/employees/$id/phone', body: {'phone': phone}))['phone']);

  // ---- তথ্য (ADR-0013) ----

  /// Uploads one photo as raw bytes. Idempotent by [id]; a 400 means it can never be stored.
  Future<void> putPhoto(
    String id, {
    required String phone,
    required String kind,
    required String contentType,
    required Uint8List bytes,
  }) =>
      _call('PUT', '/api/photos/$id', body: bytes, query: {'phone': phone, 'kind': kind}, contentType: contentType);

  /// Records in the range (server default: the last 30 days), newest first.
  Future<List<InfoRecord>> info({String? from, String? to, String? q}) async {
    final body = await _json('GET', '/api/info', query: {
      if (from != null && from.isNotEmpty) 'from': from,
      if (to != null && to.isNotEmpty) 'to': to,
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
    });
    return ((body['records'] as List?) ?? const []).cast<Json>().map(InfoRecord.fromJson).toList();
  }

  Future<CustomerLookup> customer(String phone) async =>
      CustomerLookup.fromJson(await _json('GET', '/api/customers/$phone'));

  /// Owner only: the server answers 403 for staff.
  Future<Uint8List> photoBytes(String id) async {
    final data = await _call('GET', '/api/photos/$id', responseType: ResponseType.bytes);
    return data is Uint8List ? data : Uint8List.fromList((data as List).cast<int>());
  }

  Future<void> deletePhoto(String id) => _call('DELETE', '/api/photos/$id');

  /// Admins (ADR-0020): every row of the shop as one .xlsx; marks `last_export_at`.
  /// With [from] and [to], only that period, and it marks nothing (ADR-0023).
  Future<Uint8List> exportFile({String? from, String? to}) async {
    final period = from != null && to != null;
    final data = await _call('GET', '/api/export', query: period ? {'from': from, 'to': to} : null, responseType: ResponseType.bytes);
    return data is Uint8List ? data : Uint8List.fromList((data as List).cast<int>());
  }

  // ---- app ----

  Future<AppVersion> appVersion() async => AppVersion.fromJson(await _json('GET', '/api/app/version'));
}

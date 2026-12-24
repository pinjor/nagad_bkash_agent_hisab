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
  }) async {
    final token = await _tokens.read();
    try {
      final res = await _dio.request<Object?>(
        path,
        data: body,
        queryParameters: query,
        options: Options(
          method: method,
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

  Future<void> changePin(String current, String next) =>
      _call('POST', '/api/pin', body: {'current': current, 'next': next});

  Future<String> setOwnPhone(String phone) async =>
      asStr((await _json('POST', '/api/me/phone', body: {'phone': phone}))['phone']);

  Future<String> setOwnName(String name) async =>
      asStr((await _json('POST', '/api/me/name', body: {'name': name}))['name']);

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
  }) async {
    final body = await _json('GET', '/api/reports/days', query: {
      'range': range,
      'kind': kind,
      'pocket': pocket,
      if (from != null && from.isNotEmpty) 'from': from,
      if (to != null && to.isNotEmpty) 'to': to,
    });
    return ((body['days'] as List?) ?? const []).cast<Json>().map(ReportDay.fromJson).toList();
  }

  Future<SyncResponse> sync(SyncPayload p) async =>
      SyncResponse.fromJson(await _json('POST', '/api/sync', body: p.toJson()));

  Future<void> voidTransaction(String id) => _call('POST', '/api/transactions/$id/void', body: const <String, dynamic>{});

  // ---- staff ----

  Future<List<StaffMember>> employees() async =>
      (await _jsonList('/api/employees')).map(StaffMember.fromJson).toList();

  Future<void> addEmployee({required String name, required String phone, required String pin}) =>
      _call('POST', '/api/employees', body: {'name': name, 'phone': phone, 'pin': pin});

  /// Returns the saved PIN (falls back to [pin], as the web does).
  Future<String> setEmployeePin(String id, String pin) async {
    final saved = asStr((await _json('POST', '/api/employees/$id/pin', body: {'pin': pin}))['pin']);
    return saved.isEmpty ? pin : saved;
  }

  Future<String> setEmployeePhone(String id, String phone) async =>
      asStr((await _json('POST', '/api/employees/$id/phone', body: {'phone': phone}))['phone']);

  // ---- app ----

  Future<AppVersion> appVersion() async => AppVersion.fromJson(await _json('GET', '/api/app/version'));
}

/// An API failure. [code] is the response body's `error` (e.g. `bad_login`,
/// `phone_taken`), or `failed`. A network error or timeout is status 0, code `network`.
class ApiError implements Exception {
  const ApiError(this.status, this.code);
  final int status;
  final String code;

  bool get isNetwork => status == 0;

  @override
  String toString() => 'ApiError($status, $code)';
}
